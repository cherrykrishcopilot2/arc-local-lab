# Phase 2A Host Prerequisites
Status: Failed
Purpose: Preserve the approved host preparation instruction.

## Approved Prompt

```text
Proceed with PHASE 2A only.

Phase 0 and Phase 1 have been reviewed and accepted.

The goal of Phase 2A is to make the Windows host ready for Minikube,
but DO NOT create a Kubernetes cluster yet.

Use PowerShell only.

PHASE 2A TASKS

1. Recheck available system memory before making changes.

2. Start Docker Desktop.

3. Wait for the Docker Linux engine to become healthy.

Validate using commands such as:

docker version
docker info

Do not treat the Docker CLI being installed as sufficient.
The Docker engine itself must respond successfully.

4. Select and install a pinned Helm 3 release.

IMPORTANT:
GitHub Actions Runner Controller documentation currently requires Helm 3.

Do NOT install Helm 4 for this lab.

Determine the latest appropriate non-prerelease Helm 3 release from
the official Helm project releases.

Record the selected version in:

config/versions.psd1

Then install that exact pinned version.

5. Select and install a pinned stable Minikube release.

Use an official Minikube release.

Record the selected version in:

config/versions.psd1

Then install that exact pinned version.

6. Verify:

helm version
minikube version
docker version
docker info

7. Recheck:

- total RAM
- currently available RAM
- Docker engine health

IMPORTANT SAFETY RULES

DO NOT:

- run minikube start
- create any Kubernetes cluster
- create any namespace
- modify kubeconfig
- switch Kubernetes contexts
- run kubectl create/apply/delete/patch/edit
- run helm install/upgrade/uninstall
- install ARC
- access Azure
- configure GitHub credentials

Existing scripts created during Phase 1 must not be executed if they
would create or modify Kubernetes resources.

VERSION REQUIREMENTS

Do not use:

- prerelease versions
- release candidates
- beta versions

Pin the actual installed versions in:

config/versions.psd1

Do not leave Helm or Minikube as UNRESOLVED after successful
installation.

MEMORY

Phase 0 showed approximately:

15.2 GiB total
2.28 GiB available

Do not automatically terminate arbitrary user applications.

If available RAM remains too low for the future Minikube cluster,
report that clearly and recommend what I should close manually.

Do not proceed to cluster creation.

VALIDATION

At the end report:

PHASE 2A STATUS: PASS or FAIL

Show:

1. Memory before
2. Docker Desktop state
3. Docker engine state
4. Docker version
5. Helm version selected and installed
6. Minikube version selected and installed
7. versions.psd1 changes
8. Memory after Docker starts
9. Any errors encountered
10. Whether the host is ready for Phase 2B

Then STOP and wait for approval.
```
