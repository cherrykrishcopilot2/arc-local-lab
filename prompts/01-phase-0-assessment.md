# Phase 0 Assessment
Status: Passed
Purpose: Preserve the approved read-only host assessment instruction.

## Approved Prompt

```text
Begin PHASE 0 only.

Perform the read-only laptop assessment defined in the GOAL.

Do not proceed to Phase 1, even if every prerequisite passes.

Do not install, upgrade, configure, start, stop, enable, disable, or modify anything.

Run the required PowerShell commands yourself and inspect their real output rather than asking me to run them manually.

At minimum verify:

1. Windows version
2. PowerShell version
3. CPU and logical processor count
4. Total and available RAM
5. Available disk space
6. Virtualization availability
7. WSL installation and status
8. Docker installation, Docker Desktop/engine availability and version
9. Git installation and version
10. kubectl installation and version
11. Helm installation and version
12. Minikube installation and version
13. Existing Kubernetes contexts
14. Current Kubernetes context
15. Whether any existing Minikube cluster/profile already exists

Important:

- Existing AKS contexts are READ ONLY.
- Do not switch Kubernetes contexts.
- Do not run minikube start.
- Do not run kubectl apply/create/delete/patch/edit.
- Do not run helm install/upgrade/uninstall.
- Do not use winget/choco or any installer.
- Do not modify kubeconfig.

At the end give me a PHASE 0 report containing:

Prerequisite | Detected state | Version/details | PASS/FAIL | Action needed

Then separately show:

Existing Kubernetes contexts
Current Kubernetes context
Existing Minikube profiles

Finally give:
PHASE 0 STATUS: PASS or FAIL

and the exact proposed actions for Phase 1/2, but DO NOT execute them.

Stop after the Phase 0 report and wait for my approval.
```
