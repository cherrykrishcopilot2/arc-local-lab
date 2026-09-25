# Phase 9 amendment: Helm 4 side by side

Status: Executed; Passed
Purpose: Install Helm 4 side by side for OpenTelemetry while preserving Helm 3 and existing ARC releases.

## Approved Prompt

```text
PHASE 9 AMENDMENT:

INSTALL HELM 4 SIDE-BY-SIDE FOR OPENTELEMETRY ONLY.

Do NOT restart Phase 9.

The Phase 9 resource gate and telemetry discovery already passed.

Current verified state:

Kubernetes context:
minikube

Windows available RAM:
4.434 GiB
4.636 GiB
4.672 GiB

Minikube:
841.5 MiB / 3 GiB

Docker enforced limits:
3 CPU
3072 MiB

Node:
Ready
MemoryPressure=False

ARC:
healthy
idle
zero runner Pods


==================================================
WHY THIS AMENDMENT EXISTS
==================================================

The existing:

helm.exe

is Helm:

3.22.0


Existing ARC releases were installed and validated using Helm 3:

[HelmRelease][arc]
[HelmRelease][cherry-local]


Do NOT replace or upgrade the existing helm.exe.


The current OpenTelemetry Collector chart documentation now requires:

Helm 4.0+


Therefore install Helm 4 SIDE-BY-SIDE as:

helm4.exe


Use Helm 4 only for the Phase 9 OpenTelemetry work.


==================================================
TARGET TOOL STATE
==================================================

Required final state:

helm.exe
→ Helm v3.22.0

helm4.exe
→ Helm v4.3.0


ARC:

helm.exe


OpenTelemetry:

helm4.exe


Do NOT allow helm4.exe to replace, shadow, rename, or overwrite helm.exe.


==================================================
PROMPT DOCUMENTATION
==================================================

Save this exact approved amendment as:

prompts/12a-phase-9-helm4-side-by-side.md


Update:

prompts/README.md
docs/phase-status.md


Do not overwrite:

prompts/12-phase-9-observability-opentelemetry.md


Document that:

Phase 9 master prompt originally prohibited automatic Helm upgrades.

This amendment explicitly authorizes a SIDE-BY-SIDE Helm 4 installation
while preserving Helm 3.22.0 unchanged.


==================================================
STEP 1 - CAPTURE EXISTING HELM 3
==================================================

Run:

Get-Command helm |
    Select-Object Name,Source


Run:

helm version --short


Record:

- helm.exe path
- Helm version


Expected:

Helm 3.22.0


Do not modify that binary.


==================================================
STEP 2 - VERIFY CURRENT ARC RELEASES WITH HELM 3
==================================================

Run:

helm list -n arc-systems

helm list -n arc-runners


Required:

[HelmRelease][arc]
status = deployed


[HelmRelease][cherry-local]
status = deployed


Also capture:

helm status arc -n arc-systems

helm status cherry-local -n arc-runners


This creates the pre-Helm-4 baseline.


==================================================
STEP 3 - DISCOVER OFFICIAL HELM 4.3.0 RELEASE ASSETS
==================================================

Use the existing GitHub CLI.

Run read-only:

gh release view v4.3.0 `
  --repo helm/helm


Inspect available assets.


Identify the official:

Windows amd64 Helm 4.3.0 ZIP

and its checksum asset.


Do not download from unofficial mirrors.


==================================================
STEP 4 - CREATE TEMPORARY DOWNLOAD DIRECTORY
==================================================

Create a temporary non-Git directory, for example:

$TempHelm4 = Join-Path $env:TEMP "helm4-install"


Ensure the directory is not inside the repository.


Clean only that temporary directory if it already exists.


==================================================
STEP 5 - DOWNLOAD HELM 4.3.0
==================================================

Use:

gh release download v4.3.0 `
  --repo helm/helm `
  --pattern "helm-v4.3.0-windows-amd64.zip" `
  --dir $TempHelm4


Also download the matching official checksum asset.


Do not execute the binary yet.


==================================================
STEP 6 - VERIFY DOWNLOAD CHECKSUM
==================================================

Calculate:

Get-FileHash `
  <HELM4-ZIP> `
  -Algorithm SHA256


Compare against the official checksum downloaded from:

helm/helm
v4.3.0


Required:

MATCH


If the checksum does not match:

STOP.

Delete the downloaded archive.

Do not install.


==================================================
STEP 7 - EXTRACT HELM 4
==================================================

Use:

Expand-Archive


Extract the verified ZIP into:

$TempHelm4\extracted


Locate:

windows-amd64\helm.exe


Do not modify the existing Helm 3 installation.


==================================================
STEP 8 - SELECT SAFE SIDE-BY-SIDE LOCATION
==================================================

Preferred user-local location:

$HOME\bin\helm4.exe


First determine whether:

$HOME\bin

exists and whether it is already included in:

$env:PATH


If it already exists and is on PATH:

copy the Helm 4 binary there as:

helm4.exe


If it does NOT exist or is NOT on PATH:

do NOT automatically alter PATH.

Instead place Helm 4 under a safe user-local tools directory and use its
absolute path for Phase 9.


Do NOT:

overwrite helm.exe

rename helm.exe

modify system-wide Helm package manager installation

use winget upgrade Helm.Helm

use Chocolatey upgrade on the existing Helm installation


==================================================
STEP 9 - VERIFY SIDE-BY-SIDE BINARIES
==================================================

Run:

Get-Command helm |
    Select-Object Name,Source


Run:

Get-Command helm4 |
    Select-Object Name,Source


If helm4 is not on PATH, use its absolute path instead.


Run:

helm version --short


Required:

v3.22.0


Run:

helm4 version --short


Required:

v4.3.0


CRITICAL:

helm.exe MUST still resolve to Helm 3.22.0.


If:

helm

returns Helm 4:

STOP.

Restore the Helm 3 command resolution before continuing.


==================================================
STEP 10 - ISOLATE HELM 4 LOCAL CLIENT STATE
==================================================

For Phase 9 Helm 4 operations, use a separate Helm 4 client state area.


Use process-scoped variables:

$env:HELM_CONFIG_HOME = Join-Path $HOME ".helm4\config"
$env:HELM_CACHE_HOME  = Join-Path $HOME ".helm4\cache"
$env:HELM_DATA_HOME   = Join-Path $HOME ".helm4\data"


Create these directories if required.


These variables must remain PROCESS-SCOPED.

Do NOT set them permanently for the user or system.


Reason:

avoid unnecessary sharing of Helm repository/cache/client state between:

Helm 3 ARC work

and

Helm 4 OpenTelemetry work.


Document this distinction.


==================================================
STEP 11 - VERIFY HELM 4 AGAINST MINIKUBE READ-ONLY
==================================================

Run:

kubectl config current-context


Required:

minikube


Run with Helm 4:

helm4 version --short


Then perform only read-only Kubernetes connectivity checks.


Do NOT upgrade, rollback, uninstall, or modify:

[HelmRelease][arc]

[HelmRelease][cherry-local]


Do NOT use Helm 4 to manage existing ARC releases during Phase 9.


==================================================
STEP 12 - ADD OPENTELEMETRY REPOSITORY USING HELM 4
==================================================

Using helm4.exe and the isolated Helm 4 client state:

helm4 repo add open-telemetry `
  https://open-telemetry.github.io/opentelemetry-helm-charts


Then:

helm4 repo update


==================================================
STEP 13 - DISCOVER CURRENT COLLECTOR CHART
==================================================

Run:

helm4 search repo `
  open-telemetry/opentelemetry-collector `
  --versions


Record:

- newest chart version
- app version


The prior discovery identified chart 0.157.2.

Do not assume it remains correct.

Use the ACTUAL Helm 4 repository result.


==================================================
STEP 14 - VERIFY CHART REQUIREMENTS
==================================================

Use Helm 4 to inspect:

helm4 show chart `
  open-telemetry/opentelemetry-collector `
  --version <SELECTED_VERSION>


and:

helm4 show values `
  open-telemetry/opentelemetry-collector `
  --version <SELECTED_VERSION>


Verify the selected chart supports the Phase 9 requirements:

mode: deployment

presets.kubernetesAttributes

presets.clusterMetrics

presets.kubernetesEvents

presets.kubeletMetrics

OTLP gRPC

OTLP HTTP


Do not assume field names.

Use the exact values exposed by the selected chart.


==================================================
STEP 15 - UPDATE PHASE 9 VERSION RECORD
==================================================

Record in the Phase 9 documentation:

ARC Helm client:

Helm 3.22.0


Observability Helm client:

Helm 4.3.0


OpenTelemetry Collector chart:

<ACTUAL PINNED VERSION>


OpenTelemetry Collector app version:

<ACTUAL VERSION>


Explain:

Helm 4 was installed side-by-side because the current OpenTelemetry
Collector chart requires Helm 4, while the existing ARC stack remains
managed by the Helm 3 client used to deploy it.


==================================================
STEP 16 - CONTINUE ORIGINAL PHASE 9
==================================================

Resume the previously approved Phase 9 implementation from the
OpenTelemetry chart retention/configuration stage.


From this point onward:

EVERY OpenTelemetry Helm command must explicitly use:

helm4


Examples:

helm4 pull

helm4 show

helm4 template

helm4 upgrade --install

helm4 get

helm4 status


Existing ARC commands must continue to use:

helm


Do not mix them.


==================================================
SAFETY RULE
==================================================

During Phase 9:

helm.exe
may manage:

arc
cherry-local


helm4.exe
may manage:

otel-collector


Do NOT use:

helm4 upgrade arc

helm4 upgrade cherry-local

helm4 uninstall arc

helm4 uninstall cherry-local


Do NOT use:

helm upgrade otel-collector

unless a later migration explicitly changes this policy.


==================================================
FINAL HELM 4 AMENDMENT REPORT
==================================================

Before continuing with OpenTelemetry installation report:

HELM 4 SIDE-BY-SIDE STATUS:
PASS or FAIL


Include:

1. Helm 3 path
2. Helm 3 version
3. Helm 4 path
4. Helm 4 version
5. Helm 4 checksum validation
6. helm command still resolves to Helm 3
7. helm4 command resolves to Helm 4
8. Kubernetes context
9. Existing ARC release status
10. isolated Helm 4 config/cache/data paths
11. OpenTelemetry repository status
12. selected OTel Collector chart version
13. selected Collector app version
14. confirmation ARC releases were NOT modified
15. credential scan result
16. exact point from which Phase 9 will resume


If PASS:

continue Phase 9 OpenTelemetry work.

If FAIL:

STOP.

Do not install the Collector.
```

## Result

Helm 4.3.0 was checksum-verified and installed as a separate `helm4.exe` in the existing user-local tool directory. `helm.exe` remains Helm 3.22.0 and its binary hash did not change. Helm 3 confirmed both ARC releases deployed at revision 1; context remained `minikube`. Helm 4 has separate process-scoped config, cache, and data directories and an official OpenTelemetry repository. Chart 0.173.1 (app 0.160.0) is selected and its upstream files retained. The official GitHub release did not attach the Windows ZIP, so the release note's official `get.helm.sh` ZIP and checksum URLs were used. Credential scan found no real credential candidate; two illustrative `ghp_sample...` comments in prior ARC upstream copies remain unchanged. Resume the master Phase 9 prompt at Collector configuration and render-before-install.
