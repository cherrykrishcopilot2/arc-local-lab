# Phase 6: one ephemeral ARC runner

Status: PASS. This is the single-runner lifecycle proof for the original local ARC lab goal. Phase 7 concurrency testing was not performed.

## Approved resource gate

- Windows available RAM, sampled 10 seconds apart: 4.815, 4.852, 4.860 GiB; lowest 4.815 GiB (each above the revised Phase 6 minimum of 2.00 GiB).
- Docker Minikube HostConfig: `NanoCpus=3000000000`, `Memory=3221225472` bytes (3 CPUs, 3072 MiB).
- Before the job: 743.5 MiB / 3 GiB (24.20%), CPU 10.12%; below the 1.5 GiB pre-job ceiling.
- [Node][minikube]: Ready=True, MemoryPressure=False, DiskPressure=False, PIDPressure=False. [EphemeralRunnerSet][cherry-local-9gswr] had current replicas 0; [EphemeralRunner] and runner [Pod] counts were 0.

## Observed lifecycle (UTC, 2026-09-25)

| Time | Evidence |
|---|---|
| 08:05:40 | PowerShell lifecycle monitor started before dispatch; zero runner Pods. |
| 08:06:08 | One `workflow_dispatch` run queued: [run 36111093353](https://github.com/cherrykrishcopilot2/arc-local-lab/actions/runs/36111093353), commit `e147af2c031ba6000bc625b38b3dda06a091689b`. It contains exactly one job, `validate-arc-runner`. |
| 08:06:10 | [AutoscalingListener][cherry-local-5c548b9f-listener] logged `assigned job=1`, decision=1 and scaled [EphemeralRunnerSet][cherry-local-9gswr] to one desired replica. [AutoscalingRunnerSet][cherry-local] reported one current/pending runner. |
| 08:06:13 | ARC controller created [EphemeralRunner][cherry-local-9gswr-runner-fbz26] and one [Pod][cherry-local-9gswr-runner-fbz26] in [Namespace][arc-runners], GitHub runner ID 2. The Pod scheduled on [Node][minikube] and later received IP `10.244.0.5`. |
| 08:10:24–08:10:50 | The Pod reached Running (0 restarts), registered, and ran the one GitHub job. The initial image pull took 4m0.707s. The GitHub job ran 08:10:25–08:10:50 and concluded **success**. |
| 08:10:50 | Listener logged job association with workflow run 36111093353, then `assigned job=0`, decision=0 and scaled the EphemeralRunnerSet to zero desired replicas. |
| 08:10:50–08:10:51 | Controller logged successful runner exit (code 0), removal of runner ID 2 from GitHub, EphemeralRunner finalization, and runner Pod deletion. |
| 08:10:54 | Monitor first observed zero runner Pods after the job. Final read-only checks found current/desired replicas 0, zero EphemeralRunners, zero runner Pods, and zero registered repository runners. |

The control plane remains: [AutoscalingRunnerSet][cherry-local] sets capacity; [AutoscalingListener][cherry-local-5c548b9f-listener] detects GitHub demand; [EphemeralRunnerSet][cherry-local-9gswr] creates and later removes the one [EphemeralRunner][cherry-local-9gswr-runner-fbz26]; its [Pod][cherry-local-9gswr-runner-fbz26] executes the job and is deleted after deregistration.

Actual workflow output:

```text
Runner name: cherry-local-9gswr-runner-fbz26
Runner OS: Linux
Runner arch: X64
ARC ephemeral runner validation completed successfully
```

## Resource and cleanup checks

- While the runner Pod was Running, eight monitor snapshots recorded Minikube usage. The highest captured usage was **1.117 GiB / 3 GiB (37.24%)**, CPU 24.12% at that snapshot. Peak observed CPU during the Running snapshots was 65.43%; below the Docker cgroup limit.
- After cleanup: 1.031 GiB / 3 GiB (34.38%), CPU 12.72%. This includes cached image data from the first pull.
- No `MemoryPressure=True` or `OOMKilled` appeared in the monitor log. Final [Node][minikube] conditions: Ready=True, MemoryPressure=False, DiskPressure=False, PIDPressure=False.
- `gh api repos/cherrykrishcopilot2/arc-local-lab/actions/runners` returned `total_count: 0` after ARC controller logs confirmed removal from the service. GitHub listed exactly one run for this workflow and its one job concluded success.
- The initial monitor invocation stopped before workflow dispatch because Windows PowerShell treated kubectl's empty-list notice as a terminating error. The monitor was corrected and captured nine zero-runner observations before the one dispatch. This did not affect the workflow or cluster.
- GitHub emitted a Node.js 20 deprecation warning for `actions/github-script@v7` and ran the action on Node.js 24. The job succeeded.

`phase6-lifecycle.log` is retained locally in this directory and excluded from Git by `.gitignore`. It contains timestamped ARC resource snapshots, Pod states, node conditions, and Minikube stats. `monitor-phase6.ps1` is the reusable read-only observer. Neither contains credentials.
