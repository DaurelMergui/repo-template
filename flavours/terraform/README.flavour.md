# terraform flavour

A credential-free Terraform layout with the supply-chain gates already wired. Nothing here needs a cloud account: the example module uses only the `random` provider, so every gate, including `terraform plan`, runs in CI with no secrets.

- `modules/greeting` is the example module, with a native `terraform test` suite and terraform-docs generated inputs and outputs.
- `envs/dev` is the example root module and the place the PR plan runs. State is local; add a remote backend before real use.
- `.terraform-version` is the single Terraform pin. CI installs that version; `scripts/check-versions.sh` checks it sits inside every `required_version`.
- Provider locks (`.terraform.lock.hcl`) are committed for linux, macOS and Windows. Dependabot bumps providers and the locks.
- Gates: `terraform fmt -check`, `validate`, TFLint, `terraform test`, terraform-docs drift, Trivy config, Checkov, and a plan on pull requests (shown in the job summary).
- `bash scripts/docs.sh` regenerates the module READMEs (needs Docker).

To start your own: replace `modules/greeting`, add real providers to `versions.tf`, and add a remote backend. Keep the gates.
