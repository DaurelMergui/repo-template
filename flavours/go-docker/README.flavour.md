# go-docker flavour

Go 1.27 HTTP service (`net/http`, `GET /health`), distroless non-root image, and CI that lints, tests with the race detector, scans for known vulnerabilities, builds the image and smoke-tests it. Image publishing is deliberately not included; add a job when a repo needs it.

- `go tool golangci-lint run` and `go tool govulncheck ./...` run the linter and the Go vulnerability scanner. Both are declared as `tool` dependencies in `go.mod`, so Dependabot bumps them and `go.sum` verifies them. They are not compiled into the service.
- The image has no shell. The `HEALTHCHECK` runs the binary with `-healthcheck`.
- `scripts/check-versions.sh` fails CI when `go.mod` and the Dockerfile builder image name different Go versions.
- Set the module path in `go.mod` (`bash scripts/init.sh` rewrites `github.com/OWNER/PROJECT` for you).
