# Phase 04 - GitHub authentication

## Status
PASS.

## Goal
Create a dedicated private nonproduction GitHub repository and give ARC repository-scoped authentication without storing credentials in Git.

## Starting State
Preserved Minikube profile and ARC controller were available. Phase 3 had completed; no runner scale set or GitHub Secret existed.

## Approved Prompt(s)
[Phase 4 resume/authentication](../../../prompts/07-phase-4-github-authentication.md), [repository setup](../../../prompts/07a-phase-4-github-repository.md), [repository continuation](../../../prompts/07b-phase-4-github-repository-create.md), [Secret creation](../../../prompts/07c-phase-4-github-auth-secret.md).

## Execution Summary
Resumed the preserved cluster without changing sizing. Initial repository setup stopped at missing Git identity; user supplied identity and authenticated the GitHub CLI. Created and pushed private `cherrykrishcopilot2/arc-local-lab`. After the user created a fine-grained repository-scoped credential, added [Namespace][arc-runners] and [Secret][arc-github-auth] using a local masked-input helper. A PowerShell execution-policy block was bypassed for the process only. Secret existence and `github_token` key were checked without displaying the value.

## Commands Executed
| Command | Purpose | Actual result |
|---|---|---|
| `docker info`; `minikube profile list`; `minikube status --profile=minikube` | Verify preserved lab | Existing profile/engine found. |
| `minikube start --profile=minikube` | Resume cluster | Existing cluster resumed with unchanged sizing. |
| `kubectl config current-context` | Guard Kubernetes writes | `minikube`. |
| `gh auth status`; `gh repo view` | Verify GitHub identity/repository | Dedicated private repository reachable. |
| `git push` | Publish reviewed non-secret files | Push succeeded. |
| `scripts/04-create-github-auth-secret.ps1` through process-scoped PowerShell policy bypass | Create ARC authentication Secret | [Secret][arc-github-auth] created; value not printed. |

Exact `gh repo create` and Secret helper invocation flags: Not captured in retained evidence.

## Files Created
[Authentication README](../../../arc/runners/cherry-local/auth/README.md), [Secret helper](../../../scripts/04-create-github-auth-secret.ps1), prompt records, and GitHub workflow directory in the private repository.

## Files Modified
[Git ignore](../../../.gitignore), [phase status](../../phase-status.md), repository metadata/docs. Exact complete file inventory: Not captured in retained evidence.

## Kubernetes Objects Created
[Namespace][arc-runners] isolates runner resources; [Secret][arc-github-auth] stores one `github_token` key for ARC at runtime.

## Kubernetes Objects Modified
None outside Phase 4 namespace/Secret creation.

## Helm Changes
Not applicable; ARC controller release remained deployed through Helm 3.

## Problems Encountered
Git identity missing at first attempt; a credential exposure concern in earlier setup required handling; PowerShell execution policy initially blocked the helper.

## Troubleshooting Performed
Checked Git identity/auth state and repository privacy; parsed helper script; checked Secret metadata/key only.

## Fixes Applied
User supplied Git identity/authentication; repository-scoped credential was created by user; helper ran with process-only execution-policy bypass. Credential values were never committed.

## Validation Performed
Private test repository reachable, current context `minikube`, controller healthy, [Namespace][arc-runners] Active, [Secret][arc-github-auth] Opaque with `github_token` key, no runner installed yet.

## Evidence
[Authentication handling](../../../arc/runners/cherry-local/auth/README.md), [Phase 4 prompt](../../../prompts/07c-phase-4-github-auth-secret.md), [phase status](../../phase-status.md).

## Resource Observations
After one resume, host available RAM was 1.71 GiB; later Phase 4 final check was 3.32 GiB, below the then-current Phase 5 4 GiB readiness gate. Local-lab observations, not production sizing.

## Security Validation
Secret input was masked/in memory and excluded from tracked files. A previously exposed credential was treated as compromised in the historical security investigation; actual value is absent from this record. No production repo, Azure, or AKS access.

## Git History
`a2aa8d4` initial lab; `c6c06d7` `Configure ARC test repository`; `e4ed2c0` `Document private ARC lab repository setup`; `1cd5da7` `Complete ARC GitHub authentication setup`. These were pushed to the dedicated private repository.

## Final State
Dedicated private repository and [Secret][arc-github-auth] in [Namespace][arc-runners] available to ARC; no scale set yet.

## Result
PASS.

## Known Gaps
Runner registration and lifecycle remained to be tested.

## Honeywell Translation
Repository-scoped authentication and namespace Secret references demonstrate the mechanism. Enterprise use would require approved identity/credential issuance, rotation, audit, and repository governance.

## Next Phase
Phase 5 — runner scale set installation.
