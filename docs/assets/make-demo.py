"""Build docs/assets/demo.svg: an animated terminal showing REAL output of scripts/setup.sh.

Usage: python docs/assets/make-demo.py   (run from the repo root, needs bash)
The commands run in a scratch copy of the working tree; nothing is faked, the output is
whatever the scripts print. Template-only; scripts/init.sh removes docs/assets.
"""
import html, os, shutil, subprocess, sys, tempfile

CMDS = [
    "bash scripts/setup.sh --flavour node-docker --name my-app --owner acme --agents claude,cursor --no-labels --yes",
    "cat CLAUDE.md",
    "bash scripts/sync-agents.sh --check",
    "echo '- Never log secrets.' >> AGENTS.md && bash scripts/sync-agents.sh --check",
]

def run(cmd, cwd):
    p = subprocess.run(["bash", "-c", cmd], cwd=cwd, capture_output=True, text=True)
    return (p.stdout + p.stderr).rstrip("\n").splitlines(), p.returncode

def main():
    root = os.getcwd()
    work = tempfile.mkdtemp()
    for item in os.listdir(root):
        if item in (".git", "node_modules"):
            continue
        src = os.path.join(root, item)
        (shutil.copytree if os.path.isdir(src) else shutil.copy2)(src, os.path.join(work, item))
    blocks = []
    for c in CMDS:
        out, code = run(c, work)
        blocks.append((c, out, code))
    shutil.rmtree(work, ignore_errors=True)

    W, LH, PAD, CH = 1080, 22, 20, 8.4
    lines = []  # (text, kind)
    for c, out, code in blocks:
        lines.append(("$ " + c, "cmd"))
        for o in out:
            lines.append((o, "err" if o.startswith(("stale", "FAIL")) else "out"))
        lines.append(("", "out"))
    while lines and lines[-1][0] == "":
        lines.pop()
    H = PAD * 2 + 34 + LH * len(lines)
    maxc = int((W - 2 * PAD) / CH)
    parts = [f'<svg xmlns="http://www.w3.org/2000/svg" width="{W}" height="{H}" viewBox="0 0 {W} {H}" role="img" aria-label="Terminal demo of scripts/setup.sh">',
             '<style>text{font-family:Consolas,Menlo,"DejaVu Sans Mono",monospace;font-size:14px;white-space:pre}'
             '.cmd{fill:#7ee787}.out{fill:#c9d1d9}.err{fill:#ff7b72}.l{opacity:0;animation:show .01s forwards}'
             '@keyframes show{to{opacity:1}}</style>',
             f'<rect width="{W}" height="{H}" rx="10" fill="#0d1117"/><rect width="{W}" height="34" rx="10" fill="#161b22"/>',
             '<circle cx="20" cy="17" r="6" fill="#ff5f56"/><circle cx="40" cy="17" r="6" fill="#ffbd2e"/><circle cx="60" cy="17" r="6" fill="#27c93f"/>']
    t = 0.4
    for i, (text, kind) in enumerate(lines):
        y = 34 + PAD + LH * (i + 1) - 6
        if len(text) > maxc:
            text = text[: maxc - 1] + "…"
        parts.append(f'<text class="l {kind}" x="{PAD}" y="{y}" style="animation-delay:{t:.2f}s">{html.escape(text)}</text>')
        t += 0.9 if kind == "cmd" else 0.18
    parts.append("</svg>")
    with open(os.path.join(root, "docs", "assets", "demo.svg"), "w", encoding="utf-8", newline="\n") as f:
        f.write("\n".join(parts) + "\n")
    print("wrote docs/assets/demo.svg,", len(lines), "lines,", f"{t:.1f}s")
    for c, out, code in blocks:
        print(code, c[:60])

main()
