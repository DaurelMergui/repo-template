#!/usr/bin/env python3
"""Small client for the forge that hosts this repo: GitHub or Gitea. Standard library only.

Usage: python3 scripts/forge.py <command> [args]
  api METHOD PATH [JSON]          call the REST API, print the JSON answer; {repo} is owner/name
  whoami                          login name of the current token
  repo-exists                     exit 0 when origin points at a repo that the token can see
  latest-release [OWNER/REPO]     latest release tag of a repo on github.com
  label-set NAME COLOR DESC       create or update a label
  issue-upsert TITLE FILE [--label NAME] [--existing edit|comment|keep]
                                  open an issue, or act on the open issue with that exact title
  release-publish TAG FILE...     create the release (notes from merged PRs) or replace its assets
  repo-settings [OWNER/REPO]      delete PR branches after merge

The forge comes from GITHUB_SERVER_URL and GITHUB_REPOSITORY in CI, else from the origin remote.
Token: FORGE_TOKEN; GH_TOKEN or GITHUB_TOKEN for github.com and in CI; else `gh auth token`
(github.com) or git's credential helper.
"""

import json
import mimetypes
import os
import re
import subprocess
import sys
import urllib.error
import urllib.parse
import urllib.request
import uuid

GITHUB = "https://github.com"


def run(*cmd, stdin=None):
    try:
        env = dict(os.environ, GIT_TERMINAL_PROMPT="0")
        r = subprocess.run(cmd, input=stdin, capture_output=True, text=True, env=env, check=False)  # noqa: S603 (fixed argument lists, no shell)
    except OSError:
        return ""
    return r.stdout.strip() if r.returncode == 0 else ""


def locate():
    """Return (server, owner/name) of the forge that hosts this repo."""
    server, repo = os.environ.get("GITHUB_SERVER_URL"), os.environ.get("GITHUB_REPOSITORY")
    if server and repo:
        return server.rstrip("/"), repo
    url = run("git", "remote", "get-url", "origin")
    m = re.match(r"(https?://)(?:[^@/]+@)?([^/]+)/(.+?)(?:\.git)?/?$", url)
    if m:
        return m[1] + m[2], m[3]
    m = re.match(r"(?:ssh://)?[^@]+@([^:/]+)(?::\d+)?[:/](.+?)(?:\.git)?$", url)
    if m:
        return "https://" + m[1], m[2]
    sys.exit("forge: no usable origin remote")


def token_for(server):
    # Outside CI, GH_TOKEN and GITHUB_TOKEN belong to github.com and must not reach another server.
    names = ["FORGE_TOKEN"]
    if server == GITHUB or os.environ.get("GITHUB_ACTIONS"):
        names += ["GH_TOKEN", "GITHUB_TOKEN"]
    for name in names:
        if os.environ.get(name):
            return os.environ[name]
    if server == GITHUB:
        return run("gh", "auth", "token")
    # Git for Windows' helper-selector opens a window even with GIT_TERMINAL_PROMPT=0.
    helper = run("git", "config", "--get-urlmatch", "credential.helper", server)
    chosen = "credential.helperselector.selected"
    if helper == "helper-selector" and not run("git", "config", chosen):
        return ""
    u = urllib.parse.urlparse(server)
    out = run("git", "credential", "fill", stdin=f"protocol={u.scheme}\nhost={u.netloc}\n\n")
    return dict(line.split("=", 1) for line in out.splitlines() if "=" in line).get("password", "")


def request(method, url, token="", data=None, ctype="application/json"):
    if urllib.parse.urlparse(url).scheme not in ("https", "http"):
        raise ValueError(f"refusing non-HTTP URL: {url}")
    head = {"Accept": "application/json", "User-Agent": "forge.py"}
    if token:
        head["Authorization"] = "token " + token
    if data is not None:
        head["Content-Type"] = ctype
    req = urllib.request.Request(url, method=method, data=data, headers=head)  # noqa: S310
    # The scheme is checked above, so file:// and similar cannot be reached.
    with urllib.request.urlopen(req, timeout=120) as r:  # noqa: S310  # nosemgrep
        body = r.read()
    return json.loads(body) if body else None


class Forge:
    def __init__(self, repo=None):
        self.server, here = locate()
        self.repo = repo or here
        self.github = self.server == GITHUB
        self.base = "https://api.github.com" if self.github else self.server + "/api/v1"
        self.token = token_for(self.server)

    def api(self, method, path, body=None):
        data = None if body is None else json.dumps(body).encode()
        return request(method, self.base + path.replace("{repo}", self.repo), self.token, data)

    def pages(self, path):
        sep, page = "&" if "?" in path else "?", 1
        while True:
            # Gitea caps a page at 50 by default, so 50 is the size both forges honour.
            got = self.api("GET", f"{path}{sep}per_page=50&limit=50&page={page}")
            yield from got
            if len(got) < 50:
                return
            page += 1

    def find(self, path):
        """GET that returns None on 404 and raises on any other error."""
        try:
            return self.api("GET", path)
        except urllib.error.HTTPError as e:
            if e.code == 404:
                return None
            raise

    def label(self, name):
        return next((x for x in self.pages("/repos/{repo}/labels") if x["name"] == name), None)

    def label_set(self, name, color, desc):
        old = self.label(name)
        body = {"name": name, "color": color.lstrip("#"), "description": desc}
        if not old:
            self.api("POST", "/repos/{repo}/labels", body)
        else:
            key = urllib.parse.quote(name, safe="") if self.github else old["id"]
            self.api("PATCH", f"/repos/{{repo}}/labels/{key}", body)
        print(f"label {name}: {'updated' if old else 'created'}")

    def issue_upsert(self, title, text, label=None, existing="edit"):
        issues = self.pages("/repos/{repo}/issues?state=open&type=issues")
        old = next((i for i in issues if i["title"] == title and not i.get("pull_request")), None)
        if old:
            path = f"/repos/{{repo}}/issues/{old['number']}"
            if existing == "edit":
                self.api("PATCH", path, {"body": text})
            elif existing == "comment":
                self.api("POST", path + "/comments", {"body": text})
            print(f"issue #{old['number']}: already open ({existing})")
            return
        body = {"title": title, "body": text}
        if label:
            found = self.label(label)
            if found:
                body["labels"] = [label if self.github else found["id"]]
        print(f"issue #{self.api('POST', '/repos/{repo}/issues', body)['number']}: opened")

    def release_publish(self, tag, files):
        rel = self.find(f"/repos/{{repo}}/releases/tags/{urllib.parse.quote(tag, safe='')}")
        if rel is None:
            body = {"tag_name": tag, "name": tag, "prerelease": "-" in tag}
            if self.github:
                body["generate_release_notes"] = True
            else:
                body["body"] = notes(tag)
            rel = self.api("POST", "/repos/{repo}/releases", body)
        for f in files:
            name = os.path.basename(f)
            for a in rel.get("assets") or []:
                if a["name"] == name:
                    where = "" if self.github else f"/{rel['id']}"
                    self.api("DELETE", f"/repos/{{repo}}/releases{where}/assets/{a['id']}")
            with open(f, "rb") as fh:
                data = fh.read()
            q = "?name=" + urllib.parse.quote(name)
            ctype = mimetypes.guess_type(name)[0] or "application/octet-stream"
            if self.github:
                request("POST", rel["upload_url"].split("{")[0] + q, self.token, data, ctype)
            else:
                mark = uuid.uuid4().hex
                head = (
                    f"--{mark}\r\nContent-Disposition: form-data; "
                    f'name="attachment"; filename="{name}"\r\n'
                    f"Content-Type: {ctype}\r\n\r\n"
                )
                url = f"{self.base}/repos/{self.repo}/releases/{rel['id']}/assets{q}"
                data = head.encode() + data + f"\r\n--{mark}--\r\n".encode()
                request("POST", url, self.token, data, f"multipart/form-data; boundary={mark}")
            print(f"asset {name}: uploaded")
        print(f"release {tag}: {rel['html_url']}")


def notes(tag):
    """Release notes from the merge commits since the previous version tag. Needs full history."""
    prev = run("git", "describe", "--tags", "--abbrev=0", "--match", "v*", tag + "^")
    log = run(
        "git", "log", "--first-parent", "--format=%s%x1f%b%x1e", f"{prev}..{tag}" if prev else tag
    )
    out = []
    for entry in filter(str.strip, log.split("\x1e")):
        subject, _, body = entry.strip().partition("\x1f")
        ref = re.search(r"#(\d+)", subject)
        titled = re.match(r"Merge pull request '(.+)' \(#\d+\)", subject)
        first = next((x for x in body.splitlines() if x.strip()), subject)
        text = titled[1] if titled else first if subject.startswith("Merge ") else subject
        out.append(f"- {text}" + (f" (#{ref[1]})" if ref and f"#{ref[1]}" not in text else ""))
    return "## What's changed\n\n" + "\n".join(out or ["- No merged changes found."]) + "\n"


def latest_release(repo):
    # Always github.com: tools and the public template live there, whatever forge hosts this repo.
    tok = os.environ.get("GH_COM_READ_TOKEN", "")
    if not tok:
        in_ci = os.environ.get("GITHUB_SERVER_URL")
        if in_ci == GITHUB:
            tok = os.environ.get("GH_TOKEN", "")
        elif not in_ci:
            tok = run("gh", "auth", "token")
    return request("GET", f"https://api.github.com/repos/{repo}/releases/latest", tok)["tag_name"]


def option(args, name, default=None):
    if name not in args:
        return default
    i = args.index(name)
    value = args[i + 1]
    del args[i : i + 2]
    return value


def main(argv):
    if not argv or argv[0] in ("-h", "--help"):
        print(__doc__)
        return 0 if argv else 2
    cmd, args = argv[0], list(argv[1:])
    if cmd == "latest-release":
        print(latest_release(args[0]))
    elif cmd == "api":
        payload = json.loads(args[2]) if len(args) > 2 else None
        print(json.dumps(Forge().api(args[0].upper(), args[1], payload), indent=2))
    elif cmd == "whoami":
        print(Forge().api("GET", "/user")["login"])
    elif cmd == "repo-exists":
        return 0 if Forge().find("/repos/{repo}") else 1
    elif cmd == "label-set":
        Forge().label_set(*args)
    elif cmd == "issue-upsert":
        label, existing = option(args, "--label"), option(args, "--existing", "edit")
        with open(args[1], encoding="utf-8") as fh:
            Forge().issue_upsert(args[0], fh.read(), label, existing)
    elif cmd == "release-publish":
        Forge().release_publish(args[0], args[1:])
    elif cmd == "repo-settings":
        f = Forge(args[0] if args else None)
        key = "delete_branch_on_merge" if f.github else "default_delete_branch_after_merge"
        print(f"{f.repo}: {key}={f.api('PATCH', '/repos/{repo}', {key: True})[key]}")
    else:
        print(f"forge: unknown command {cmd}", file=sys.stderr)
        return 2
    return 0


if __name__ == "__main__":
    # Shell scripts capture this output; on Windows a \r would end up in their variables.
    sys.stdout.reconfigure(newline="\n")
    try:
        sys.exit(main(sys.argv[1:]))
    except urllib.error.HTTPError as err:
        sys.exit(f"forge: HTTP {err.code} {err.url}: {err.read().decode(errors='replace')[:300]}")
    except (urllib.error.URLError, OSError, IndexError, ValueError) as err:
        sys.exit(f"forge: {type(err).__name__}: {err}")
