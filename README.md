# ipshita_github_actions_reusable_workflows

Reusable GitHub Actions workflows so every repository gets the same lint, test, Terraform and container checks from a five-line caller file instead of a copy-pasted pipeline.

| Workflow | What it does | Needs from the caller |
|---|---|---|
| [`python-ci.yml`](.github/workflows/python-ci.yml) | Installs the project, runs a linter once and the tests on every Python version you list | `contents: read` |
| [`terraform-ci.yml`](.github/workflows/terraform-ci.yml) | `terraform fmt -check`, `init -backend=false`, `validate`. No cloud credentials | `contents: read` |
| [`terraform-plan.yml`](.github/workflows/terraform-plan.yml) | Assumes an AWS role through OIDC, runs `terraform plan`, writes it to the job summary | `id-token: write`, `contents: read` |
| [`container-scan.yml`](.github/workflows/container-scan.yml) | Builds the image (never pushes it) and scans it with Trivy; fails on HIGH/CRITICAL | `contents: read` |
| [`workflow-lint.yml`](.github/workflows/workflow-lint.yml) | Runs `actionlint` on the caller's workflow files | `contents: read` |

## Use one

```yaml
# .github/workflows/ci.yml in your project
name: CI
on:
  push:
    branches: [main]
  pull_request:

permissions:
  contents: read

jobs:
  python:
    uses: IpshitaChaudhary/ipshita_github_actions_reusable_workflows/.github/workflows/python-ci.yml@v1
    with:
      python-versions: '["3.11", "3.12"]'
```

More callers are in [`examples/`](examples). Pin `@v1` to follow compatible updates, or pin a full commit SHA for the strictest setup.

## Inputs

**python-ci**: `python-versions` (JSON array, default `["3.11", "3.12"]`), `working-directory` (`.`), `requirements-file` (`requirements-dev.txt`), `lint-command` (`ruff check .`, empty string skips linting), `test-command` (`pytest -q`).

**terraform-ci**: `working-directory` (`.`), `terraform-version` (`latest`, pin it in real projects).

**terraform-plan**: `aws-role-to-assume` (required), `aws-region` (`us-east-1`), `working-directory`, `terraform-version`, `var-file`. The caller job must grant `id-token: write`, otherwise the nested job is refused before it starts.

**container-scan**: `context` (`.`), `dockerfile` (the build uses the context's own `Dockerfile` when empty), `severity` (`HIGH,CRITICAL`), `ignore-unfixed` (`true`), `fail-on-findings` (`true`; set `false` to report only).

**workflow-lint**: `actionlint-version` (pinned release).

## Design choices

- **Every third-party action is pinned to a commit SHA**, with the version in a comment. Dependabot ([config](.github/dependabot.yml)) opens a weekly PR that moves both. A moved tag can no longer change what runs in your pipeline.
- **Least privilege by default.** Each workflow declares `permissions: contents: read`. Only `terraform-plan` asks for `id-token: write`, and it lives in its own file so projects that only validate never need to grant it.
- **No long-lived cloud keys.** Plans use OIDC to assume a role. Terraform validation uses `init -backend=false`, so it runs without credentials.
- **Inputs never go straight into a shell line.** Commands such as `lint-command` are passed through an environment variable and run with `bash -c "$VAR"`, which avoids expression injection.
- **Checkouts do not keep the token** (`persist-credentials: false`), because nothing here pushes.
- **The scan is deterministic for the fixture.** It builds from `scratch`, so the result never depends on today's vulnerability feed. The Trivy step also lists a mirror for the vulnerability database because the primary one is rate limited now and then.

## How it is tested

[`ci.yml`](.github/workflows/ci.yml) calls the workflows from this same repository against tiny projects in [`tests/fixtures`](tests/fixtures): a Python module with tests, a Terraform module that needs no provider, and a `scratch` image. `workflow-lint` also lints the workflow files themselves. `terraform-plan` is only linted: running it needs a real cloud role, so it is not exercised in CI.

Run the same checks locally:

```bash
pip install actionlint-py && actionlint .github/workflows/*.yml examples/*.yml
cd tests/fixtures/python-app && pip install -r requirements-dev.txt && ruff check . && pytest -q
cd ../terraform-module && terraform fmt -check && terraform init -backend=false && terraform validate
```

## Releasing

Tag a release (`v1.0.0`) and keep the moving major tag `v1` on the latest compatible commit, so callers on `@v1` get fixes without editing their files.
