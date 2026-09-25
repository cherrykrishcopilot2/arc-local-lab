# Approved phase prompts

This directory preserves the user's approved instructions as supplied in this Codex session. Each prompt file has a status and, after its phase runs, a result. Files for future phases are created only when their instructions are actually provided and approved.

| File | Instruction | Current status |
|---|---|---|
| 00-goal.md | Overall ARC lab goal | Executed |
| 01-phase-0-assessment.md | Read-only host assessment | Passed |
| 02-phase-1-workspace.md | Reproducible workspace | Passed |
| 03-phase-2a-host-prerequisites.md | Host tool installation and Docker startup | Failed at initial RAM gate |
| 04-phase-2a-readiness-recheck.md | Revised 3 CPU, 3072 MiB sizing and 4 GiB gate | Passed |
| 05-phase-2b-minikube.md | Local cluster creation and validation | Failed at RAM preflight |
| 05a-phase-2b-minikube-retry.md | Stable-memory retry of local cluster creation | Failed at RAM gate |
| 05b-phase-2b-minikube-retry-2.md | Second stable-memory retry of local cluster creation | Passed |
| 06-phase-3-arc-controller.md | ARC controller install and retained artifacts | Passed |
| 06a-session-shutdown.md | Safe stop of local Minikube ARC lab | Passed |
| 07-phase-4-github-authentication.md | Resume preserved lab and configure test-repository authentication | Resume passed; authentication completed in 07c |
| 07a-phase-4-github-repository.md | Initialize and publish dedicated private test repository | Stopped at Git identity gate |
| 07b-phase-4-github-repository-create.md | Continue identity setup and publish private test repository | Passed |
| 07c-phase-4-github-auth-secret.md | Create ARC GitHub authentication Secret securely | Passed |
| 08-phase-5-readiness.md | Read-only readiness gate for runner scale set installation | Failed at stable RAM gate |
| 08a-phase-5-readiness-retry.md | Revised 4 GiB-only RAM gate and readiness retry | Failed at RAM gate |
| 08b-phase-5-resource-diagnostic.md | Resume preserved lab and compare Minikube resource layers | Passed; limits enforced, node capacity overstated |
| 09-phase-5-runner-scale-set-install.md | Install and validate pinned cherry-local runner scale set | Passed |

