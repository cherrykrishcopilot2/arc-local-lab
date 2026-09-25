# GitHub authentication for cherry-local

The dedicated test repository is `https://github.com/cherrykrishcopilot2/arc-local-lab`.

```text
GitHub repository
        ↓
[AutoscalingRunnerSet][cherry-local]
        ↓ githubConfigSecret
[Secret][arc-github-auth] in [Namespace][arc-runners]
        ↓ github_token key
GitHub API
```

The Secret contains a repository-scoped fine-grained GitHub PAT. Its value is entered only at the local secure PowerShell prompt in `scripts/04-create-github-auth-secret.ps1`; it must never be copied into this workspace or a Git commit. `helm/runner-values.yaml` stores only the repository URL and Secret name. The script refuses to overwrite an existing Secret and checks that the current Kubernetes context is exactly `minikube` before its Kubernetes write.

This GitHub authentication lets ARC communicate with the GitHub API. It is separate from any future Azure workload identity:

```text
[Runner Pod] → [ServiceAccount] → AKS OIDC → UAMI → Azure resources
```

Azure workload identity is outside this local lab's current phase; no Azure resource was changed.
