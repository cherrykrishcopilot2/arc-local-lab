# Phase status

The original goal in `prompts/00-goal.md` is the canonical plan: Phase 0 assessment, Phase 1 project structure, Phase 2 Minikube, Phase 3 ARC controller, Phase 4 GitHub authentication, Phase 5 RunnerScaleSet, Phase 6 one-job ephemeral lifecycle, Phase 7 concurrency/maxRunners, and Phase 8 cleanup/rebuild/final architecture. Supporting checks and retries below do not create or renumber phases. Phases 0-7 have passed after documented retries; the initial Phase 6 and Phase 7 memory-gate failures remain in their histories. Phase 8 is pending. The complete queued-job-to-zero-runner-Pods proof was demonstrated in Phase 6.

The approved Phase 5 installation record is `prompts/08-phase-5-runner-scale-set.md`. The Phase 6 prompt is recorded in `prompts/09-phase-6-runner-validation.md`; the Phase 7 prompt is recorded in `prompts/10-phase-7-concurrency.md`; `11-phase-8-cleanup-rebuild.md` remains reserved. No Phase 6 workflow or runner lifecycle test was performed during the earlier alignment update.

## Phase 0 — read-only assessment: PASS; readiness gaps recorded

- Windows 11 Pro build 26100; PowerShell 7.6.5.
- Intel Core Ultra 5 235U: 12 cores, 14 logical processors.
- About 15.2 GiB RAM total and 2.28 GiB available at assessment; 394.43 GiB free on C:.
- Hypervisor present and WSL 2.7.14.0 installed; Ubuntu and docker-desktop distributions stopped. Processor firmware virtualization field reported false and will need rechecking if cluster startup fails.
- Docker Desktop 4.91.0 and Docker CLI 29.8.0 installed; Docker engine unavailable.
- Git 2.55.0.windows.5 and kubectl client v1.36.1 installed.
- Helm and Minikube not found.
- No Kubernetes contexts, no current context, and no default Minikube profile found.
- The user reviewed and accepted the assessment, then authorized Phase 1 only.

## Phase 1 — workspace: PASS

- Created the requested project tree, including documentation, version placeholders, Helm values, PowerShell scripts, and a manual workflow.
- All seven PowerShell scripts and the data file parsed without errors.
- All seven version pins remain UNRESOLVED.
- Required YAML fields and indentation were checked statically; no YAML parser is installed, so full YAML parsing remains for a later phase.
- Credential-pattern scan found no values. No kubeconfig or Minikube profile appeared, and Docker Desktop remained stopped.
- No installation, service start, context change, Kubernetes or Helm write, Azure access, GitHub mutation, or credential creation was performed.

## Phase 2A — Windows host prerequisites: PASS after readiness recheck

- Before changes: 14.86 GiB total RAM, 2.10 GiB available.
- Docker Desktop 4.91.0.239619 initially failed to start because sailor-ingest.sock could not be renamed. The user quit the error dialog and reopened Desktop. No reset or socket-file repair was performed.
- Docker Linux engine is now healthy: client/server 29.8.0; docker version and docker info both exit 0.
- Installed official stable Helm 3.22.0 and Minikube 1.39.0 from checksum-verified Windows amd64 assets in the per-user arc-local-lab bin directory; user PATH includes that directory.
- versions.psd1 records actual installed host tool versions and official SHA-256 release-asset checksums. ARC chart versions remain unresolved for later phases.
- At the initial Phase 2A close: 14.86 GiB total RAM, 1.76 GiB available; the original 5 GiB preflight gate failed.
- Approved sizing revision: 3 CPUs, 3072 MiB Minikube memory, and a 4 GiB available-host-RAM gate (3 GiB cluster plus about 1 GiB headroom).
- Readiness recheck: 14.86 GiB total RAM, 4.92 GiB available. Docker Desktop is running; Docker Linux engine 29.8.0 responds successfully. Helm 3.22.0 and Minikube 1.39.0 both exit 0. Phase 2B is ready for approval but was not executed.
- No Minikube profile exists; kubeconfig remains absent. No cluster, namespace, ARC resource, Azure change, or GitHub credential was created.

## Phase 2B initial attempt — local Minikube cluster: FAIL at memory preflight

- Approved prompt saved verbatim in prompts/05-phase-2b-minikube.md before execution.
- Read-only preflight passed at 5.00 GiB available RAM, Docker Linux engine healthy, Helm 3.22.0, Minikube 1.39.0, no current context, no profile, and no Minikube Docker container.
- scripts/02-minikube.ps1 -Execute rechecked available RAM at 2.92 GiB and threw before the minikube start command. No cluster was created.
- Five follow-up memory samples were 2.95, 2.95, 2.96, 2.92, and 2.87 GiB. The 4 GiB gate remains unmet.
- Minikube profile directory contains no profile; kubeconfig remains absent. Phase 3 is not ready.

## Phase 2B retry 1 — stable RAM gate: FAIL

- Approved retry prompt saved in prompts/05a-phase-2b-minikube-retry.md before execution. Previous Phase 2B attempt remains Failed.
- Docker Linux engine 29.8.0 healthy; Minikube 1.39.0; no profile, Minikube container, or current Kubernetes context before retry.
- Stable RAM samples 10 seconds apart: 3.84, 3.92, 3.93 GiB. Lowest 3.84 GiB; shortfall to the 4 GiB minimum is about 0.16 GiB.
- scripts/02-minikube.ps1 -Execute stopped before minikube start. Its shortfall message initially showed 0.00 GiB due a numeric overload; the reporting calculation was corrected and parsed without error.
- Read-only follow-up: minikube status reported profile not found, no profile or Docker container exists, kubeconfig absent, context unset, Docker engine healthy. No Kubernetes version, node, namespaces, or system Pods are available to validate.
- Phase 3 is not ready. The user must free RAM manually and approve another Phase 2B retry.

## Phase 2B retry 2 — local Minikube cluster: PASS

- Approved retry prompt saved in prompts/05b-phase-2b-minikube-retry-2.md. Both earlier Phase 2B attempts remain recorded as Failed.
- Preflight: Docker Linux engine 29.8.0 healthy, Minikube v1.39.0, no profile, current context unset.
- Stable available RAM readings 10 seconds apart: 5.18, 5.23, 6.71 GiB. Lowest 5.18 GiB; all passed the 4 GiB gate.
- Ran `scripts/02-minikube.ps1 -Execute`, which executed `minikube start --profile=minikube --driver=docker --cpus=3 --memory=3072`. Immediately checked that current context was exactly `minikube`.
- Validation: Minikube host, kubelet, API server Running; kubeconfig Configured. Profile `minikube` reports OK with Docker driver and one node.
- Kubernetes server v1.37.0. [Node][minikube] is Ready. `default`, `kube-node-lease`, `kube-public`, and `kube-system` namespaces are Active. Eight kube-system Pods are 1/1 Running with zero restarts.
- Startup warned of unreachable registry.k8s.io and the node was briefly NotReady at age 5 seconds. It became Ready; every requested read-only validation exited 0.
- No ARC resources or lab namespaces created. Phase 3 is ready for separate approval and was not executed.

## Phase 3 — ARC controller: PASS

- Saved the approved Phase 3 prompt and artifact-retention addendum in `prompts/06-phase-3-arc-controller.md`.
- Preflight: context `minikube`; Minikube host/kubelet/API server Running; [Node][minikube] Ready; Docker Linux engine 29.8.0 healthy; Helm 3.22.0; 1.78 GiB host RAM available.
- Selected official stable `gha-runner-scale-set-controller` chart 0.14.2 (OCI digest `sha256:3081ba15c41f0aa791058dedd2a7406fece24c9aeaa94956c268e5099427a452`) and pinned it in `config/versions.psd1`.
- Saved the unmodified upstream chart, complete default values, render including four CRDs, deployed manifest, Helm values and status, and README under `arc/controller/`.
- The render had four ARC CRDs plus ServiceAccount, ClusterRole, ClusterRoleBinding, Role, RoleBinding, and Deployment. `--create-namespace` created [Namespace][arc-systems] separately.
- Installed release `arc` with the pinned OCI chart and `--wait --timeout 5m`; Helm reports deployed. [Namespace][arc-systems] Active; [Deployment][arc-gha-rs-controller] 1/1 Available; [Pod][arc-gha-rs-controller-674cf6b948-hdbgc] 1/1 Running, zero restarts.
- Controller ServiceAccount and RBAC present; four `actions.github.com/v1alpha1` CRDs and API resources available. Logs show startup and workers; Events show successful GHCR image pull.
- No [Namespace][arc-runners], runner scale set, listener, ephemeral runner, or runner Pod. All 30 retained controller files passed a credential-shaped-value scan.
- A final read-only `helm status` call initially failed because that PowerShell process did not have the per-user Helm bin directory on PATH. Repeating it with the directory added returned `deployed`; no Kubernetes write was attempted in either call.
- Phase 4 is ready for separate approval and was not executed.

## Safe session shutdown — PASS

- Pre-shutdown context was exactly `minikube`; Minikube host, kubelet, and API server Running; [Node][minikube] Ready. [Deployment][arc-gha-rs-controller] 1/1 Available, its Pod 1/1 Running with zero restarts, Helm release `arc` deployed.
- Ran `minikube stop --profile=minikube` and received `1 node stopped`. No delete, uninstall, namespace change, or ARC modification was performed.
- Post-stop `minikube status --profile=minikube` reported host, kubelet, apiserver, and kubeconfig Stopped (exit code 7). Profile list still showed `minikube` Stopped; the Minikube Docker container existed but was exited.
- The Minikube profile directory and kubeconfig file remain. The kubeconfig's context list is now empty and current context unset; kubeconfig was not manually edited. Verify `minikube` context after restarting the profile before any Kubernetes write.
- No Docker containers were running. Used supported graceful `docker desktop stop` without `--force`; subsequent Desktop status could not retrieve a running engine (exit code 1) and Desktop/backend process count was zero.
- All completed implementation phases remain Passed. Phase 4 was not executed.
- NEXT: Phase 4 — GitHub authentication for the dedicated test repository, after restarting Docker Desktop and Minikube and re-verifying context.

## Lab resume — PASS; Phase 4 authentication — WAITING FOR USER INPUT

- Docker Linux engine 29.8.0 healthy. Preserved `minikube` profile was Stopped; resumed it with exactly `minikube start --profile=minikube`, with no changed sizing, driver, Kubernetes, or networking flags.
- Minikube restored current kubeconfig context `minikube`. Host, kubelet, and API server Running; kubeconfig Configured; [Node][minikube] Ready. All eight kube-system Pods Running.
- [Namespace][arc-systems] Active; Helm release `arc` deployed; four ARC CRDs retained. [Deployment][arc-gha-rs-controller] briefly showed 0/1 during startup, then 1/1 Available. Its Pod is 1/1 Running with two cold-start restarts. Previous controller logs show a temporary Kubernetes API timeout; current logs show normal controller startup.
- Host available RAM after startup: 1.71 GiB. Phase 5 runner deployment is blocked until additional host memory is freed.
- No dedicated test repository URL was explicitly supplied. Asked for its URL and confirmation that a fine-grained PAT has Administration: Read and write for that repository; did not request the token in chat.
- Phase 4 stopped before any [Namespace][arc-runners], [Secret][arc-github-auth], runner configuration update, or runner scale set creation. Phase 5 was not executed.
- Approved instruction and both resume/Phase 4 results are recorded in `prompts/07-phase-4-github-authentication.md`.

## Phase 4 repository prerequisite initial attempt — STOPPED AT GIT IDENTITY

- Saved the approved repository setup instruction in `prompts/07a-phase-4-github-repository.md`.
- `.gitignore` covers credential, token/PAT/key, kubeconfig, temporary, log, and local environment files. A review-term scan found only the approved prompt; a credential-shaped scan found zero matches.
- Git 2.55.0.windows.5. Initial `git status` returned exit code 128 because the workspace had no repository, as expected. Ran `git init` and `git branch -M main` only in `C:\Users\CharanSaiM\arc-local-lab`.
- Repository-local and inherited `git config user.name` and `git config user.email` were both missing. Stopped and requested a repository-local author identity. Global Git configuration was not changed.
- No staging, commit, GitHub CLI check, remote, GitHub repository, push, runner-values URL update, ARC PAT, or Kubernetes Secret occurred.
- Continue this prerequisite from the Git identity gate after the user responds. Phase 4 authentication and Phase 5 remain incomplete.

## Phase 4 repository prerequisite continuation — PASS

- The user supplied Git author `Charan Sai M <Charansai.7.7.7c@gmail.com>`. Configured both values only in this repository's `.git/config`; global Git configuration was untouched.
- Security review: `.gitignore` retained; pre-stage and corrected staged credential-shaped scans found zero matches. Initial `git grep -E` scan failed on PCRE syntax and was rerun with `git grep -P`.
- Committed 59 reviewed lab files on `main`: `a2aa8d459c10df22628dd3b25292477da9f876a7`.
- Installed official GitHub CLI 2.101.0. Initial `winget install` failed on an unrelated Microsoft Store agreement prompt; installing the verified `GitHub.cli` package from the `winget` source succeeded.
- Authenticated GitHub CLI by interactive browser/device login as personal account `cherrykrishcopilot2` for HTTPS Git. The future ARC PAT was not used.
- Confirmed the repository did not exist, then created `cherrykrishcopilot2/arc-local-lab` as an empty PRIVATE GitHub repository. Origin: `https://github.com/cherrykrishcopilot2/arc-local-lab.git`.
- Pushed initial `main` and verified the private repository, matching remote commit, default branch, expected files, clean Git status, and `main` tracking `origin/main`.
- Updated `helm/runner-values.yaml` with non-secret `githubConfigUrl: https://github.com/cherrykrishcopilot2/arc-local-lab` and `githubConfigSecret: arc-github-auth`; retained `cherry-local`, min 0, max 2. Committed and pushed as `c6c06d7514cf5ac26f0c7daec1ca9dd697cace7f`.
- No ARC PAT, [Namespace][arc-runners], [Secret][arc-github-auth], scale set, or runner Pod was created. Phase 4 authentication remains pending; Phase 5 is blocked by incomplete authentication and low available host RAM.
- Next: manually create a fine-grained ARC PAT scoped only to this dedicated repository with Administration: Read and write; then resume Phase 4 for its namespace and Secret.

## Phase 4 GitHub Secret continuation — PASS

- User reports a new fine-grained ARC PAT created manually for `cherrykrishcopilot2/arc-local-lab`; its value was neither requested nor received by Codex.
- Context `minikube`; [Node][minikube] Ready; ARC controller Deployment 1/1 Available and Pod 1/1 Running; Helm release `arc` deployed. Available host RAM: 2.94 GiB.
- Before creation, [Namespace][arc-runners] was NotFound and AutoscalingRunnerSet, AutoscalingListener, EphemeralRunnerSet, and EphemeralRunner resources were absent. Created only [Namespace][arc-runners] and verified it Active.
- Created credential-free `scripts/04-create-github-auth-secret.ps1`, using local `Read-Host -AsSecureString`, in-memory JSON piped to `kubectl apply -f -`, temporary-variable clearing, and metadata-only validation. PowerShell parser found zero errors; helper, prompt, and runner values had zero credential-shaped matches.
- Codex could not guarantee a masked input path outside the model conversation, so the user ran the helper in a local PowerShell terminal. Windows PowerShell initially blocked script execution. Codex supplied a child `powershell.exe` invocation with a process-scoped `-ExecutionPolicy Bypass` override; Codex did not change persistent execution policy. The user entered the PAT locally, outside the conversation.
- Read-only verification found [Secret][arc-github-auth] in [Namespace][arc-runners], type Opaque, with exactly one `github_token` key (93 bytes). The token value was not displayed or exported. The approved PAT setup is scoped to the dedicated repository with Administration: Read and write; Kubernetes Secret metadata cannot independently prove GitHub token permissions.
- Final state: context `minikube`; [Node][minikube] Ready; [Namespace][arc-systems] and [Namespace][arc-runners] Active; [Deployment][arc-gha-rs-controller] 1/1 Available; controller Pod 1/1 Running; Helm release `arc` deployed. AutoscalingRunnerSets, AutoscalingListeners, EphemeralRunnerSets, EphemeralRunners, and runner Pods: none.
- Available host RAM at final validation was 3.32 GiB, below the approved 4 GiB readiness threshold. Phase 5 runner deployment remains blocked until additional host RAM is freed. No runner scale set was installed.
- Added non-secret authentication architecture documentation at `arc/runners/cherry-local/auth/README.md`. Scanned all 62 tracked and pending files for credential-shaped values: zero matches and zero read failures. The helper parsed with zero errors.

## Phase 5 readiness gate — FAIL

- Three available host RAM readings 10 seconds apart: 3.39, 3.44, 3.44 GiB. Lowest 3.39 GiB, which is 0.61 GiB below the required 4 GiB and below the preferred 5 GiB.
- Context `minikube`; Minikube host, kubelet, and API server Running; kubeconfig Configured. [Node][minikube] Ready. All eight kube-system Pods Running.
- [Deployment][arc-gha-rs-controller] 1/1 Available; controller Pod 1/1 Running; Helm release `arc` deployed. The last 27 controller log lines contained no error, authentication, Kubernetes API, RBAC, or reconciliation-failure matches.
- Four ARC CRDs and API resources present. [Namespace][arc-runners] Active. [Secret][arc-github-auth] Opaque with one `github_token` key (93 bytes). No Secret value was printed or decoded.
- `helm/runner-values.yaml` matches the approved non-secret repository URL, Secret name, scale-set name `cherry-local`, minimum 0, and maximum 2.
- No AutoscalingRunnerSet, AutoscalingListener, EphemeralRunnerSet, EphemeralRunner, or runner Pod exists. GitHub CLI confirmed the dedicated repository is reachable and private.
- Git working tree was clean before these documentation edits. All 62 tracked files passed a credential-shaped-value scan with zero matches.
- Initial `gh` command lookup failed because the tool's PATH lacked GitHub CLI; retrying its absolute installed path succeeded. An ad hoc shortfall calculation initially printed 1.00 GiB due an integer overload; corrected result is 0.61 GiB. No persistent script was changed.
- Saved the exact approved readiness prompt and result in `prompts/08-phase-5-readiness.md`. No Helm install, Kubernetes write, ARC runner resource, or GitHub workflow was executed. Phase 5 installation remains pending separate approval after the RAM gate passes.

## Phase 5 readiness retry — FAIL

- Policy update: the prior 5 GiB preferred target is removed. The approved gate is now **three available-host-RAM readings, 10 seconds apart, each at least 4.00 GiB**. Minikube CPU and memory allocations are unchanged.
- Readings: 3.263, 3.349, and 3.385 GiB. Lowest 3.263 GiB; shortfall from 4.00 GiB is 0.737 GiB.
- The memory gate failed, so the conditional Kubernetes, ARC, Secret, runner-resource, and GitHub checks were not repeated. Their earlier results remain recorded above; no current-state claim is inferred from them.
- No Kubernetes, Docker, Minikube, ARC controller, Secret, Helm release, or GitHub state was changed. Phase 5 installation was not executed and is not ready.
- The approved policy update and retry result are recorded in `prompts/08a-phase-5-readiness-retry.md`. The earlier failed readiness history remains intact.

## Lab resume and Phase 5 resource diagnostic — PASS; classification A

- After laptop restart, Docker Linux engine 29.8.0 was healthy. The existing `minikube` Docker profile was Stopped. Resumed it with exactly `minikube start --profile=minikube`; no sizing, driver, Kubernetes version, or networking flags were changed.
- Context returned to `minikube`; host, kubelet, and API server Running; [Node][minikube] Ready. All eight kube-system Pods Running. [Namespace][arc-systems] Active; [Deployment][arc-gha-rs-controller] 1/1 Available; controller Pod Running; Helm release `arc` deployed; all four ARC CRDs retained.
- [Namespace][arc-runners] Active. [Secret][arc-github-auth] Opaque with one `github_token` key (93 bytes); no value was displayed. No AutoscalingRunnerSet, AutoscalingListener, EphemeralRunnerSet, EphemeralRunner, or runner Pod exists.
- Requested and saved Minikube profile settings: Docker driver, 3 CPUs, 3072 MiB. Docker HostConfig: NanoCpus=3000000000, Memory=3221225472 bytes, MemorySwap=3221225472 bytes. Container cgroups: `cpu.max=300000 100000` (3 CPUs), `memory.max=3221225472` bytes (3072 MiB).
- Docker snapshot: CPU 11.90%; memory 819.6 MiB / 3 GiB (26.68%). The node's Linux host view reports `nproc=14` and `free -h` memory 7.2 GiB total, 1.4 GiB used, 5.8 GiB available.
- Kubernetes reports Capacity and Allocatable of 14 CPUs and 7536788Ki memory (about 7.188 GiB), reflecting the larger WSL host view. Node conditions: MemoryPressure=False, DiskPressure=False, PIDPressure=False, Ready=True. Allocated resources: CPU requests 850m, limits 100m; memory requests 220Mi, limits 220Mi.
- **Classification A: limits correctly enforced.** Docker and cgroup values enforce 3 CPUs and 3072 MiB. Linux host tools and Kubernetes Capacity/Allocatable report larger host resources, so the scheduler may overestimate usable capacity. The 4 GiB Windows free-RAM readiness gate remains unchanged; enforced limits provide a technical reason to review it later, but this snapshot does not establish a safe lower threshold.
- Earlier failed-readiness documentation was credential-scanned, committed as `71122ac7e56ba41450b3f465b1ee2abdf5440a27`, and pushed before the diagnostic. Approved prompt and complete diagnostic are in `prompts/08b-phase-5-resource-diagnostic.md`. No runner scale set installation or Kubernetes resource write occurred.

## Phase 5 — cherry-local runner scale set: PASS

- Preflight: context `minikube`; [Node][minikube] Ready with no MemoryPressure, DiskPressure, or PIDPressure. ARC controller Deployment 1/1 Available, Pod Running, Helm release `arc` deployed. [Namespace][arc-runners] Active and [Secret][arc-github-auth] Opaque with one `github_token` key. No scale set, listener, ephemeral runner, or runner Pod existed.
- Docker runtime remained limited to 3 CPUs and 3072 MiB. Pre-install usage was 698.3 MiB / 3 GiB (22.73%) at 14.82% CPU, well below its memory limit. The approved 4 GiB Windows host RAM gate was explicitly deferred for Phase 5 control resources; it remains required before Phase 6 starts a runner Pod.
- Selected official `gha-runner-scale-set` chart and app version 0.14.2 to match the controller; digest `sha256:579e3a1bdf4032b3c3de3e9b0880a4a6d3c1989a67c06010f680c1cc49524d11`. Pinned this in `config/versions.psd1`, retained the unmodified upstream chart and full defaults, and saved a local render.
- The first `helm template` failed because the chart's client-side `lookup` could not discover the controller ServiceAccount. Added the chart-supported explicit [ServiceAccount][arc-gha-rs-controller] reference in `helm/runner-values.yaml`, preserving the five approved runner settings. The corrected render succeeded. It contained only a ServiceAccount, manager Role, manager RoleBinding, and [AutoscalingRunnerSet][cherry-local]; it referenced the existing Secret by name and rendered no Secret value.
- Rechecked context `minikube`, then ran `helm upgrade --install cherry-local oci://ghcr.io/actions/actions-runner-controller-charts/gha-runner-scale-set --version 0.14.2 --namespace arc-runners -f .\helm\runner-values.yaml --wait --timeout 5m`. Helm reports `deployed`, revision 1.
- [AutoscalingRunnerSet][cherry-local] Running with GitHub scale-set ID 1, minRunners 0, maxRunners 2. ARC created [AutoscalingListener][cherry-local-5c548b9f-listener] and its 1/1 Running Pod in `arc-systems`, plus [EphemeralRunnerSet][cherry-local-9gswr] in `arc-runners` with desired replicas 0. No [EphemeralRunner] or runner [Pod] exists.
- Controller logs show GitHub scale-set registration; listener logs show a successful registration-token request, Actions session creation, message polling, and target runner count 0. No authentication, 401/403, permission, or repository-not-found error was observed.
- Saved Helm deployed manifest, user values, computed values, and status under `arc/runners/cherry-local/deployed/`; documented the architecture in `arc/runners/cherry-local/README.md`. Post-install usage was 737 MiB / 3 GiB (23.99%), a snapshot difference of about +38.7 MiB; node remains Ready and MemoryPressure=False.
- Credential scan of all tracked and generated files found no real credential candidates. Two token-shaped matches are illustrative examples in the unmodified upstream `values.yaml` and `default-values.yaml`. Rendered and deployed artifacts contain no Secret object or token-shaped value. No workflow was run and Phase 6 was not executed.
- `git diff --cached --check` reported Helm-generated whitespace in the retained render and deployed manifest and a final blank line in upstream defaults. The artifact content was left as generated; no upstream template was changed.

## Goal alignment check — PASS

- The original `prompts/00-goal.md` remains the canonical Phase 0-8 implementation plan. The final proof still requires one successful GitHub job, one ephemeral runner Pod, deregistration, Pod deletion, and a return to zero runner Pods.
- Corrected the Phase 5 installation prompt path to `prompts/08-phase-5-runner-scale-set.md`; the prior `09` filename is no longer used. Supporting Phase 5 readiness, retry, and diagnostic records remain unchanged. The Phase 6, 7, and 8 prompt filenames are reserved as `09`, `10`, and `11` respectively.
- Phase 5 had already passed before this documentation correction. The scale set was not reinstalled, no Kubernetes resource was changed, and Phase 6 was not executed.

## Phase 6 — one-job runner lifecycle: FAIL at host memory gate

- Available Windows physical RAM readings (10 seconds apart): 2.690, 2.734, 2.746 GiB. Lowest: 2.690 GiB, or 1.310 GiB below the required 4.00 GiB.
- The approved rule requires all three readings to reach at least 4.00 GiB. Stopped at Step 1. No workflow file was created or pushed, no GitHub Actions run was triggered, and no runner Pod was intentionally created.
- Kubernetes context, cluster, ARC, runner resources, Docker runtime, and GitHub state were not rechecked after the failed gate. No Kubernetes or GitHub write occurred. Phase 7 remains pending.
- Next: free host RAM manually, then retry Phase 6 from the three-reading memory gate. Do not reduce the 4.00 GiB threshold.

## Phase 6 retry — revised single-runner resource policy

- Previous Phase 6 gate: three Windows available-RAM readings of at least 4.00 GiB. Its failed result remains recorded above and committed as `134ced4c245accf8233073cb5d2601cf48785d8f`.
- Revised Phase 6 gate: three Windows available-RAM readings, 10 seconds apart, each at least 2.00 GiB; Docker Minikube CPU limit 3 CPUs and hard memory limit 3072 MiB; pre-job Minikube memory usage at most 1.5 GiB; [Node][minikube] Ready with MemoryPressure=False, DiskPressure=False, PIDPressure=False; [EphemeralRunner] count 0, runner [Pod] count 0, and [EphemeralRunnerSet] desired replicas 0.
- This Phase 6-only policy follows the completed Phase 5 diagnostic that verified the Docker/cgroup memory boundary. Phase 7 concurrency has no changed resource policy.
- Retry outcome: **PASS**. Windows RAM was 4.815, 4.852, and 4.860 GiB. Docker limits were 3 CPUs/3072 MiB; pre-job Minikube usage 743.5 MiB/3 GiB. [Node][minikube] Ready with all pressure conditions False; zero initial runner Pods and EphemeralRunners.
- One manual GitHub workflow run `36111093353` and one job succeeded. Listener demand and runner-set capacity rose to one; [EphemeralRunnerSet][cherry-local-9gswr] scaled 0→1→0; [EphemeralRunner][cherry-local-9gswr-runner-fbz26] and its one [Pod] ran the job on [Node][minikube], then were deleted. ARC removed GitHub runner ID 2; repository runner count returned to zero.
- Peak observed Minikube usage while the runner Pod was Running: 1.117 GiB/3 GiB (37.24%). After cleanup: 1.031 GiB/3 GiB. No OOMKilled or MemoryPressure=True; final node Ready and runner Pod count zero. The original Phase 6 queued-job-to-zero-runner-Pods goal was demonstrated. Full evidence: `arc/runners/cherry-local/validation/README.md` and local ignored `phase6-lifecycle.log`.
- Next canonical phase: Phase 7 — concurrency and maxRunners behavior. It was not executed during Phase 6.

## Phase 7 — concurrency and maxRunners: FAIL at host memory gate

- Three Windows available physical RAM readings, 10 seconds apart: 2.046, 2.049, and 1.983 GiB. Lowest: 1.983 GiB, 0.017 GiB below the approved 2.00 GiB minimum.
- The third reading failed Step 1, so the Phase 7 attempt stopped. Docker limits/usage, node conditions, Kubernetes context, ARC state, and zero-runner state were not rechecked after this failure; prior Phase 6 findings remain historical.
- No concurrency workflow was created, committed, pushed, or dispatched. No runner Pods were intentionally created, and no Kubernetes, Docker, ARC, GitHub, or Azure resource was changed.
- Approved prompt and attempt result: `prompts/10-phase-7-concurrency.md`. Next: manually free RAM and retry Phase 7 from the three-reading safety gate. Phase 8 remains pending.

## Phase 7 retry — concurrency and maxRunners: PASS

- After Teams was closed, Windows available RAM readings were 3.756, 3.629, 3.660 GiB (minimum 3.629 GiB). Docker limits remained 3 CPUs/3072 MiB; pre-test Minikube usage 861.5 MiB/3 GiB; [Node][minikube] Ready and all pressure conditions False. Controller and listener healthy; runner count started at zero; [AutoscalingRunnerSet][cherry-local] retained min 0/max 2.
- Manual-only matrix workflow `arc-concurrency-test.yml` was committed as `a89d977a522928ef520f867089ef9c88f847561f` and pushed. Exactly one workflow run `36119377153` created three jobs. Slots 1 and 3 ran concurrently while slot 2 was queued. ARC desired, EphemeralRunner, and runner Pod counts peaked at 2. After the first two jobs completed, ARC deregistered and deleted their ephemeral runners/Pods, created a third runner for slot 2, and completed that job. All three job and workflow conclusions were success.
- The monitor recorded 146 observations; peak Minikube usage 1.137 GiB/3 GiB (37.90%). No OOMKilled, FailedScheduling, or MemoryPressure=True. Final EphemeralRunnerSet desired/current 0, EphemeralRunners 0, runner Pods 0, GitHub registered runners 0; node Ready with MemoryPressure=False. See `arc/runners/cherry-local/validation/phase7-concurrency.md` and locally retained ignored log.
- Phase 8 remains pending and was not executed.

## Phase 8 — cleanup, rebuild, final architecture: PENDING

Phase 8 is intentionally deferred until the end of the extended learning lab. It has not been executed.

## Phase 9 — OpenTelemetry and ARC observability: IN PROGRESS

- Phase 9A resource preflight passed: available Windows RAM 4.434, 4.636, 4.672 GiB; Minikube 841.5 MiB / 3 GiB; Docker limits 3 CPUs/3072 MiB; [Node][minikube] Ready without pressure; ARC idle at zero runners.
- Phase 9B read-only discovery is retained in `observability/otel/evidence/discovery.md`. The current ARC controller/listener have no exposed metrics endpoint; Kubernetes events, cluster state, and kubelet resource metrics are available for Collector validation. Custom GitHub/ARC lifecycle correlation is required.
- The master prompt originally prohibited automatic Helm upgrades. The approved `12a` amendment explicitly authorizes **side-by-side** Helm 4.3.0 for OpenTelemetry only, while retaining Helm 3.22.0 for existing ARC releases.
- Helm 4.3.0 Windows amd64 ZIP matched the official SHA-256 `304ea163cce4d9ad14e189c01846c6a34de9cfdfe48536ae54b2e8ba7884e67c`. It was installed as `C:\Users\CharanSaiM\AppData\Local\arc-local-lab\bin\helm4.exe`; the original `helm.exe` binary hash was unchanged and still reports v3.22.0.
- Before Helm 4 use, Helm 3 reported `[HelmRelease][arc]` deployed at revision 1 in `[Namespace][arc-systems]` and `[HelmRelease][cherry-local]` deployed at revision 1 in `[Namespace][arc-runners]`; context was `minikube`.
- Helm 4 uses process-scoped `HELM_CONFIG_HOME=C:\Users\CharanSaiM\.helm4\config`, `HELM_CACHE_HOME=C:\Users\CharanSaiM\.helm4\cache`, and `HELM_DATA_HOME=C:\Users\CharanSaiM\.helm4\data`. Its isolated official OpenTelemetry repository lists Collector chart 0.173.1, app 0.160.0. The chart README requires Helm 4.0+. The exact chart and full defaults are retained under `observability/otel/upstream/`.
- GitHub release assets did not include the Windows ZIP itself; its release notes link the official `get.helm.sh` ZIP and SHA-256 file, which were used. A credential-shape scan found only the two existing illustrative `ghp_sample...` examples in the ARC upstream chart and copied defaults (reported twice by the scan); no real credential candidate was found.
- Next: render and inspect the pinned Collector configuration, then continue the approved Phase 9 gates. Existing ARC releases remain managed only by Helm 3. Phase 8 remains pending.

## Phase 9 earlier core validation — OTEL CORE PASS; PROMETHEUS PASS; GRAFANA INITIALLY SKIPPED

All human-readable times in this Phase 9 result are IST (UTC+05:30). The machine-readable lifecycle JSON retains UTC source timestamps and labeled IST equivalents.

- The approved Phase 9A Windows RAM readings were 4.434, 4.636, and 4.672 GiB. Minikube baseline was 841.5 MiB / 3 GiB, with [Node][minikube] Ready and MemoryPressure=False. Pre-workflow readings were 4.380, 4.403, and 4.426 GiB; Minikube was 1.026 GiB / 3 GiB.
- Helm 4.3.0 remained isolated as `helm4.exe` and was used only for observability releases. Helm 3.22.0 and the existing ARC releases were preserved. The official OpenTelemetry chart 0.173.1 (app 0.160.0) runs as [Deployment][otel-collector] 1/1 in [Namespace][observability], with a 50m CPU/96Mi memory request and 250m CPU/256Mi memory limit. Rendered and deployed artifacts are retained in `observability/otel/`.
- The first optional Prometheus-exporter Collector upgrade failed because the Kubernetes Collector distribution did not include that exporter. Helm reported the failure; the previous Pod remained healthy. The official contrib distribution at the same app version corrected it. Collector Helm revision 8 is deployed, OTLP remains available, and [Service][otel-collector] exposes processed metrics on 8889.
- Kubernetes cluster and kubelet metrics, Kubernetes Events, resource metadata, a synthetic OTLP log and metric, runner Pod/container resource samples, and a lifecycle OTLP log plus six gauge metrics were observed. The synthetic and lifecycle OTLP requests returned HTTP 200. Minikube post-core installation was 897.1 MiB / 3 GiB.
- Exactly one Phase 9 GitHub workflow run, `36133604807`, was dispatched at 17:42:25 IST on 2026-09-25. It succeeded with one job and one [EphemeralRunner][cherry-local-9gswr-runner-4fzws] / [Pod][cherry-local-9gswr-runner-4fzws]. Listener demand was recorded at 17:42:26.951 IST, desired capacity 1 at 17:42:26.961 IST, Pod creation at 17:42:29 IST, job start at 17:42:40 IST, job completion and controller Pod deletion at 17:43:03 IST, and desired capacity returned to zero. Final runner Pods, EphemeralRunners, and GitHub registered runners were zero.
- The live PowerShell observer failed after dispatch on GitHub DateTime parsing. No second workflow was run. Read-only recovery from GitHub, ARC logs, Kubernetes Events, OTel logs, and a timestamped final zero-Pod check reconstructed the run. Queue-to-start was 15 s (workflow creation proxy), Pod startup 1 s (second-resolution approximation), job duration 23 s, Pod lifetime 34 s, and maximum concurrent runners 1. The 177.374 s cleanup observation is a **late upper bound**, not actual cleanup latency; controller logs show deletion in the same second as completion.
- The Prometheus resource gate passed with Windows RAM 3.819 GiB, Minikube 1.091 GiB / 3 GiB, node Ready, and MemoryPressure=False. Official chart 29.33.1 (app v3.15.0) installed one [Deployment][prometheus-server] 1/1. `up{job="otel-collector"}=1` and one `k8s_node_cpu_usage` series were queryable. Its request is 50m CPU/128Mi memory, limit 250m CPU/256Mi memory, and storage is ephemeral with 2 h/100 MB retention. Immediately after install, Minikube used 1.137 GiB / 3 GiB; later it used 1.094 GiB / 3 GiB. These are snapshots; no continuous Minikube peak was retained.
- Grafana's post-Prometheus gate passed at about 1.09 GiB / 3 GiB and no node memory pressure. Official chart 13.2.5 (app 13.2.2) and a nine-panel dashboard were rendered without a Secret or credential value. The request to create [Secret][grafana-admin] was rejected, so no Grafana release or Pod was installed. The separate request to resend the existing lifecycle OTLP sample after Prometheus installation was rejected, so Prometheus storage of custom lifecycle gauges is unproved. The original Collector OTLP proof remains valid.
- The current configuration has no exposed ARC controller/listener metrics endpoint, no live periodic desired-runner-count metric, no durable Prometheus storage, no deployed Grafana dashboard, and no precise cleanup latency from the failed live observer. The local kubelet receiver uses a Minikube-only certificate-verification exception. No Azure or AKS resource was accessed. Phase 8 remains deferred; no subsequent phase was executed.
- Earlier read-only snapshot at 18:35:48 IST on 2026-09-25: Windows available RAM 2.120 GiB; Minikube 1.113 GiB / 3 GiB; [Deployment][otel-collector] and [Deployment][prometheus-server] each 1/1; their Pods Running; Helm 4 releases deployed at revisions 8 and 1 respectively; existing Helm 3 ARC releases still deployed at revision 1. At **that time** no [Secret][grafana-admin] or Grafana release existed. Validator passed with zero runner Pods, zero EphemeralRunners, desired capacity zero, and zero GitHub registered runners.

## Phase 9 Grafana continuation — initial post-resume stop at host RAM gate

All human-readable times in this continuation are IST (UTC+05:30). The original core/Prometheus proof above remains historical evidence; it was not replaced or repeated with a second workflow.

- After the initial Secret creation request had been rejected, `[Secret][grafana-admin]` was later created once from an in-memory generated password. No password value was printed or retained. Helm 4 Grafana chart 13.2.5/app 13.2.2 revision 1 failed at 192Mi/150m; Pod lastState showed `OOMKilled`, exit 137. Revision 2 added longer startup timing and 250m CPU but still ran at 192Mi; it failed with `Progress deadline exceeded` and further OOMKilled observations. Both revisions used the existing Secret; it was not rotated.
- A local values correction to 512Mi memory limit, 250m CPU limit, 128Mi memory request, long startup probe, and Recreate strategy was prepared but **not deployed**. Its CPU request remains 25m, while the latest approved requirement is 50m; the retained rendered file predates the 512Mi edit. These must be reconciled before any future deployment.
- The user manually stopped Minikube. On 2026-09-25, the existing profile was resumed with exactly `minikube start --profile=minikube`, preserving Docker driver, 3 CPUs, 3072 MiB, kubeconfig and Kubernetes v1.37.0. Context `minikube`; `[Node][minikube]` Ready with MemoryPressure=False, DiskPressure=False, PIDPressure=False. Helm 4 `grafana` revision 2 was **failed**, `[Deployment][grafana]` 0/1 with two Pods 0/1. The resumed OTel Deployment was 1/1; Prometheus recovered from its immediate restart state to 1/1 on the next check. ARC EphemeralRunnerSet desired 0, EphemeralRunners 0, runner Pods 0 at the first post-resume read.
- New Grafana pre-retry gate requires three Windows available-RAM readings 10 seconds apart **all >=2.00 GiB**, Minikube memory **<=1.50 GiB/3 GiB**, Docker hard limits 3 CPUs/3072 MiB, healthy node and existing deployments. First readings: **1.532, 1.560, 1.557 GiB**; Minikube **1.442 GiB/3 GiB**. User-requested recheck: **1.753, 1.793, 1.823 GiB**; Minikube **1.425 GiB/3 GiB**. Both host gates failed; lowest latest reading was 0.247 GiB short. No Grafana retry or other Kubernetes write occurred after this failure.
- At this initial stop point, OTel core and Prometheus were proven; Grafana remained unavailable. The later successful retry is recorded below.

## Phase 9 Grafana retry — PASS

- User-requested recheck passed the three-reading Windows host RAM gate: **3.524, 3.544, 3.581 GiB** available, 10 seconds apart, all >=2.00 GiB. Minikube pre-retry was **1.403 GiB/3 GiB**, below the <=1.50 GiB threshold. Docker limits remained 3 CPUs/3072 MiB; context `minikube`; `[Node][minikube]` Ready with all pressure conditions False; OTel/Prometheus 1/1 and ARC idle at zero runners.
- Both old Grafana Pods were confirmed OOMKilled, exit 137, under 192Mi. Corrected local values to 50m CPU/128Mi memory requests, 250m CPU/512Mi limits and a longer startup probe. The first corrected Helm 4 attempt requested `Recreate`, but **revision 3 failed** before Deployment update: server-side apply retained the old `rollingUpdate` fields, which Kubernetes forbids alongside `Recreate`. The failed command and revision were preserved; no Secret was recreated or rotated.
- Changed only the chart-supported rollout strategy to `RollingUpdate` with `maxSurge: 0`, `maxUnavailable: 1` to replace Pods one at a time. Re-rendered and linted chart 13.2.5 (app 13.2.2), verified no Secret object or credential value, checked context immediately before write, then `helm4 upgrade --install grafana` succeeded at **revision 4 deployed**. `[Deployment][grafana]` 1/1; one `[Pod][grafana-8865bd656-ppx6z]` 1/1 Running with **0 restarts** at final validation. Previous Pods were removed by the rollout.
- Read-only validator passed Grafana 13.2.2 health API (`database=ok`), provisioned Prometheus datasource, an actual Prometheus query via Grafana's datasource proxy, dashboard UID `arc-local-lifecycle`, **9 panels**, and timezone `Asia/Kolkata`. The admin Secret was read only into process memory over localhost and never printed. Helm manifest, user/computed values and status are retained under `observability/grafana/deployed/` after credential-shaped scanning.
- At idle, the active-runner panel returned **0 from `vector(0)` fallback** and Kubernetes independently showed zero runner Pods. The other eight dashboard queries had **NO DATA**. The live desired-runner metric is not emitted; custom ARC lifecycle series were absent from Prometheus. No new workflow was dispatched to populate them. `kubectl top pod` failed because the Metrics API is unavailable, so the existing Prometheus kubelet series supplied Grafana working-set **324,067,328 bytes (~309.1 MiB)** and CPU **~14m** as point-in-time local observations.
- Final read-only snapshot: Windows available RAM **3.889 GiB**; Minikube **1.706 GiB/3 GiB**, below the 2.70 GiB monitoring stop level; [Node][minikube] Ready and no pressure; OTel, Prometheus, Grafana each 1/1; Grafana Pod zero restarts; EphemeralRunnerSet desired/current 0, EphemeralRunners 0, runner Pods 0. During successful Grafana startup, Minikube snapshot reached **1.808 GiB/3 GiB**. Highest observed snapshot from earlier failed two-Pod attempts was 2.361 GiB/3 GiB, not a continuous peak.
- **PHASE 9: PASS. OTEL CORE: PASS. PROMETHEUS: PASS. GRAFANA: PASS**, with dashboard data gaps stated above. See [Grafana validation](../observability/grafana/evidence/grafana-validation.md) and [Phase 9 traceability](phase-traceability/phase-09-observability/README.md). Phase 8 remains deferred; no later phase was executed.

## Phase 9 BRD observability extension — PARTIAL coverage, platform PASS

- Approved extension [prompt](../prompts/12d-phase-9-brd-observability-extension.md) preserved the original phases. No Phase 8 operation or new GitHub workflow occurred. Human-readable times here are IST.
- The [20-requirement metric contract](observability/brd-metric-contract.md), [actual inventory](../observability/prometheus/evidence/brd-metric-inventory.md), [alert candidates](observability/brd-alert-candidates.md) and [Honeywell translation](phase9-local-to-honeywell-observability.md) identify implemented, partial, gap and enterprise-only signals. Native ARC metrics endpoint remains unavailable in this installation.
- The PowerShell lifecycle observer sent six real ARC idle-state zeros and ten labeled replay measurements/counters for the **same retained successful run**. OTel accepted logs/metrics (HTTP 200), and Prometheus queries returned **all 16** normalized metric names with values. Replay is not live telemetry; cleanup 177.374 s remains a late upper bound. See [custom metric validation](../observability/prometheus/evidence/brd-custom-metric-validation.md).
- Existing Grafana chart 13.2.5/app 13.2.2 was updated in place from Helm revision 4 through **6** for the [37-panel BRD dashboard](../observability/grafana/dashboards/arc-local-lifecycle.json). Seven sections cover Demand, Capacity, Performance, Resources, Reliability, Usage and FinOps. The updated validator passed Grafana 13.2.2 health, Prometheus datasource/proxy and IST timezone. Of 22 queried panels, 12 had nonzero data, eight had valid zero series, and two idle runner CPU/memory panels had no series; eight text panels explicitly document gaps/future enterprise work. See [panel validation](../observability/grafana/evidence/brd-dashboard-validation.md).
- Before the Grafana write, context was `minikube`, Windows available 4.737 GiB (≈5.09 GB), Minikube 1.347 GiB/3 GiB (≈1.45/3.22 GB), node Ready and MemoryPressure=False, OTel/Prometheus/Grafana 1/1, no runner Pod. Afterward Grafana was 1/1 with one Pod, zero restarts; Windows available 4.018 GiB (≈4.31 GB), Minikube 1.544 GiB/3 GiB (≈1.66/3.22 GB). No additional Deployment, product, Secret, ARC change or workflow was created.
- **BRD OBSERVABILITY COVERAGE: PARTIAL.** Live `0 → 1 → 0` metric transitions, precise queue/cleanup timing, multi-run histograms/rates, runner resource requests/limits, enterprise cost and durable telemetry remain unproven or unavailable. A **separately approved** new workflow would be required to test live metric transitions; none was dispatched. Phase 8 remains deferred.
- Final dashboard metadata correction was deployed as Grafana Helm revision **6** after a fresh gate: context `minikube`, Windows available ≈4.001 GB, Minikube ≈1.781 GB (below 2.20 GB stop level), node Ready/no pressure, all observability Deployments 1/1 and no runner Pods. Final validation: Grafana revision 6 deployed, one Pod 1/1 with zero restarts; Minikube 1.525 GiB/3 GiB (≈1.64/3.22 GB), Windows available 4.034 GiB (≈4.33 GB). The validator passed seven sections/37 panels and IST timezone. Existing local Collector accepted a final current-state/replay refresh; no GitHub workflow was run.

## Phase 9 configuration explanation — documentation follow-up

- Added the [pipeline and PowerShell guide](observability/pipeline-and-script-guide.md) to explain effective OTel, Prometheus and Grafana configuration, data flow, one-shot versus continuous metrics, file provisioning, scripts and Honeywell POC translation. Added comment-based help to all Phase 9 PowerShell scripts and corrected stale component README statements. This follow-up changed **documentation and comments only**; no Helm, Kubernetes, ARC, Docker or GitHub workflow operation was performed.

## Phase 9H — ARC native metrics: PARTIAL metric contract; pipeline PASS

- Approved [Phase 9H prompt](../prompts/13-phase-9h-arc-native-metrics.md). Chart 0.14.2 was checked against the official latest stable release. Helm 3 upgraded `[HelmRelease][arc]` revision 1→2 with only controller/listener metrics arguments and Pod port 8080; `[HelmRelease][cherry-local]` remained unchanged at min 0/max 2. Both localhost-only `/metrics` checks returned HTTP 200. The endpoints had four controller and, after one job, twelve listener metric families.
- Helm 4 upgraded OTel revision 8→9 with a restricted Pod-discovery receiver scraping controller/listener every 10 s. Prometheus stored native `gha_*` series from the existing Collector exporter; no direct scrape bypass or public ARC Service was added. Grafana's final revision is 9, with a 60-panel dashboard in 10 sections; its read-only validator queried `gha_max_runners=2` through Grafana's Prometheus datasource.
- Exactly one dedicated private-repository run, [36222877263](https://github.com/cherrykrishcopilot2/arc-local-lab/actions/runs/36222877263), succeeded on `[Pod][cherry-local-9gswr-runner-bw9xh]`. A 52-sample observer saw desired capacity, pending/running EphemeralRunner and the runner Pod rise 0→1→0. Started/completed counters each reached 1; startup histogram count 1/sum 13 s and execution histogram count 1/sum 29 s. Kubelet's observed Pod peaks were ~0.061 vCPU and ~177.55 MB (169.33 MiB). Final Kubernetes runner Pods and EphemeralRunners were zero; GitHub runner API count zero; node Ready with MemoryPressure=False; OTel, Prometheus and Grafana 1/1.
- **Unresolved native-gauge discrepancy:** `gha_registered_runners` stayed at 1 for the full three-minute observation and a later check even though GitHub and Kubernetes reported zero. Nonzero `gha_busy_runners` and `gha_running_jobs` were not caught by 3-second sampling. The dashboard marks registered-runner data as an ARC-reported diagnostic and uses controller running ephemeral runners for current capacity. Do not use the stale gauge alone for enterprise cleanup alerts. A single histogram sample cannot establish meaningful percentiles.
- GitHub CLI's previous saved token was invalid; the existing ARC PAT could read the private repository but lacked Actions API access. The user completed a separate GitHub CLI device authorization. No PAT, Grafana password or Kubernetes Secret value was printed or saved. A background observer path bug was fixed before dispatch, and an absent Helm 4 Grafana repository alias was handled using the retained pinned upstream chart. See [Phase 9H evidence](../observability/arc-native/README.md), [native source mapping](observability/arc-native-metrics.md) and [execution trace](phase-traceability/phase-09-observability/README.md). Phase 8 remains deferred.

## Phase 9H-L — cleanup truth and stale gauge guardrails: PASS with active-runner proof gap

- The earlier read-only investigation traced `gha_registered_runners=1` to the ARC listener even after the GitHub runner API, runner Pods and EphemeralRunners were zero. Phase 9H-L preserved this metric as an ARC-reported diagnostic; it did not rewrite or mask it.
- Grafana's new **RUNNER CLEANUP TRUTH** section has six related panels, including guarded actual cleanup state, Runner Pod count and ARC registration discrepancy. Missing or stale required telemetry produces UNKNOWN rather than a false CLEAN. The currently idle Prometheus query results were cleanup `0=CLEAN`, runner Pods `0`, controller pending `0`, controller running `0`, listener desired `0`, raw ARC registration `0`, and discrepancy `0=CONSISTENT`. Prior stale `1` evidence remains historical; no stale condition was fabricated.
- `[HelmRelease][grafana]` was upgraded with Helm 4 from revision 9 to 10 after render, lint, Prometheus query checks and the host-memory gate. The existing `[Secret][grafana-admin]`, Grafana resource requests/limits, ARC, Collector and Prometheus configurations remained unchanged. Grafana API/datasource/dashboard validation passed for 63 panels in 11 sections. Node MemoryPressure=False after rollout.
- The [alert policy](observability/brd-alert-candidates.md) prohibits `gha_registered_runners > 0` alone. The conceptual **Runner cleanup suspected stuck** alert has **THRESHOLD TO BE DEFINED**; GitHub API is external corroboration, not continuously collected. Active Runner Pod label behavior and a live stale-to-discrepancy transition were not exercised because this subphase prohibited workflow dispatch.
- No Phase 8 or Phase 9I work was performed. See [query evidence](../observability/grafana/evidence/cleanup-truth-validation.md) and [9H-L execution trace](phase-traceability/phase-09-observability/README.md#9h-l---cleanup-truth-and-stale-gauge-guardrails).

## Phase 9H-M — BRD dashboard completeness and Job ID correlation: PASS with local retention gaps

- The [BRD completeness matrix](observability/brd-dashboard-completeness.md) maps the requested FRs to operator questions and LOCAL IMPLEMENTED/PARTIAL/GAP/FUTURE HONEYWELL states. GitHub Jobs API returned Job ID **108351313017**, run **36222877263**, runner ID **26** and runner name `cherry-local-9gswr-runner-bw9xh`. The retained ARC/Kubernetes observer sampled the same exact `[EphemeralRunner][cherry-local-9gswr-runner-bw9xh]` and `[Pod][cherry-local-9gswr-runner-bw9xh]`; the one-job mapping is PROVEN.
- The commented [08f correlation script](../scripts/08f-job-runner-correlation.ps1) generated a sanitized [record](../observability/job-correlation/correlation.json) and sent one bounded **LOCAL POC ONLY** OTLP info series. Prometheus returned `arc_job_runner_info=1` with Job ID, run ID, runner and Pod labels. The Explorer uses a two-hour `last_over_time` query because a one-shot instant selector vanished after the shorter lookback. This is ephemeral local data, not the enterprise pattern.
- The separate **ARC Job & Runner Explorer** dashboard has **17 panels and four variables**; Job ID is a mapping-table column and filter. The existing BRD operations dashboard remains **63 panels/11 sections** with all six cleanup panels intact and a link to Explorer. Grafana Helm 4 revision **10 → 13** is deployed; rev 11 exposed the one-shot lookback issue, rev 12 corrected it, and rev 13 added Grafana's Labels-to-fields table transformation. The original Grafana resources and `[Secret][grafana-admin]` were not changed or recreated; no new Deployment was installed.
- GitHub job duration is **26 s**. The 17 s job-created-to-started interval is explicitly a proxy, not exact queue wait; one native ARC startup sample was 13 s. Pod Ready and exact cleanup timestamps were not retained. Historical peak CPU **0.061 CPU/vCPU** and memory **177.55 MB / 0.17755 GB** are from retained Phase 9H Prometheus evidence; current Pod resource series have **NO RETAINED SERIES** after the two-hour window. No failure reason was invented for the successful job, and no local Azure cost was fabricated.
- Final Grafana validator passed API health, Prometheus datasource, both provisioned dashboards, Job ID/runner labels, and current cleanup state. Final snapshot: Windows available **3.356 GiB**, Minikube **2.151/3 GiB**, `[Node][minikube]` MemoryPressure=False. A rev-12 pre-write measurement was only **1.060 GiB** available host RAM; the upgrade succeeded, but that below-prior-gate condition is retained as a safety issue. Before the final rev-13 write, the user freed RAM and three readings ten seconds apart passed **3.348/3.387/3.389 GiB**.
- No workflow, Phase 8, Phase 9I, ARC/OTel/Prometheus configuration change, new heavy component, AKS/Azure access, or metric rewrite occurred. See the [9H-M execution trace](phase-traceability/phase-09-observability/README.md#9h-m---brd-dashboard-completeness-and-job-to-runner-correlation). Honeywell production uses structured identity events/logs plus low-cardinality numeric metrics, not per-job Prometheus labels.





