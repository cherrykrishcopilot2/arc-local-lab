# Phase 7: concurrency and maxRunners=2

Status: PASS. Exactly one manual workflow run created three simultaneously eligible matrix jobs. ARC served at most two jobs at once, queued the third for capacity, and returned to zero ephemeral runners and runner Pods. Phase 8 was not executed.

## Resource and state preflight

- Windows available RAM readings, 10 seconds apart: **3.756, 3.629, 3.660 GiB**; lowest 3.629 GiB. All exceeded the Phase 7 minimum of 2.00 GiB.
- Docker Minikube hard limits: `NanoCpus=3000000000`, `Memory=3221225472` bytes (3 CPUs, 3072 MiB). Docker Linux engine healthy.
- Pre-test Minikube usage: **861.5 MiB / 3 GiB (28.04%)**, below the 1.2 GiB ceiling. Immediately before dispatch it was 860.4 MiB / 3 GiB.
- Context `minikube`; [Node][minikube] Ready=True, MemoryPressure=False, DiskPressure=False, PIDPressure=False. [Deployment][arc-gha-rs-controller] 1/1 Available; controller and [AutoscalingListener][cherry-local-5c548b9f-listener] Pods Running.
- [AutoscalingRunnerSet][cherry-local] remained `minRunners=0`, `maxRunners=2`. [EphemeralRunnerSet][cherry-local-9gswr] current/desired 0; [EphemeralRunner] count 0; runner [Pod] count 0. The workflow had no previous runs.

## Workflow and observed capacity

- Workflow: `.github/workflows/arc-concurrency-test.yml`, commit `a89d977a522928ef520f867089ef9c88f847561f`; manual `workflow_dispatch` only. One matrix job definition uses `slot: [1, 2, 3]`, `max-parallel: 3`, and `runs-on: cherry-local`. Each job executes one `actions/github-script@v7` step and remains active for about 45 seconds.
- Exactly one dispatch: [GitHub run 36119377153](https://github.com/cherrykrishcopilot2/arc-local-lab/actions/runs/36119377153), created 2026-09-25 09:36:21 UTC. GitHub listed exactly three jobs for this run and only one run for the workflow.
- 09:36:22–09:36:23 UTC: listener calculated target runner counts 1 and then 2, with `max=2`; it scaled [EphemeralRunnerSet][cherry-local-9gswr] to 2. Controller created [EphemeralRunner][cherry-local-9gswr-runner-fwtn2] / matching [Pod] (runner ID 3) and [EphemeralRunner][cherry-local-9gswr-runner-56xlh] / matching [Pod] (runner ID 4) in [Namespace][arc-runners]. These Pods ran concurrently on [Node][minikube].
- A 09:36:43 UTC monitor snapshot recorded slot **1 in_progress**, slot **3 in_progress**, and slot **2 queued**, while exactly two runner Pods were Running and the EphemeralRunnerSet desired count was 2. Eight snapshots showed two jobs in progress with the third queued. GitHub was allowed `max-parallel: 3`; ARC's `maxRunners: 2` enforced the observed capacity limit.
- Slots 1 and 3 completed successfully at 09:37:30 UTC. Controller logs show both runners deregistered and both Pods deleted at 09:37:31. It created [EphemeralRunner][cherry-local-9gswr-runner-gwcl6] and its [Pod] (runner ID 5) at 09:37:32 for the waiting slot 2. Slot 2 started at 09:37:42, completed at 09:38:35, and succeeded. Controller removed runner ID 5 and deleted its Pod at 09:38:36.
- The first two runner Pods were last observed together at 09:37:29 UTC; the third runner Pod was first observed at 09:37:34. The monitor first observed zero Pods again at 09:38:39.

| Matrix slot | Runner and Pod name | Job start (UTC) | Job completion (UTC) | Conclusion |
|---|---|---|---|---|
| 1 | `cherry-local-9gswr-runner-56xlh` | 09:36:36 | 09:37:30 | success |
| 2 | `cherry-local-9gswr-runner-gwcl6` | 09:37:42 | 09:38:35 | success |
| 3 | `cherry-local-9gswr-runner-fwtn2` | 09:36:36 | 09:37:30 | success |

Each GitHub job log names a distinct runner and reports `OS: Linux`, `Arch: X64`, and its slot completion. Each ephemeral runner served one job. Overall workflow conclusion: **success**.

## Observed flow

```text
3 queued jobs
        ↓
maxRunners = 2
        ↓
2 ephemeral runners and Pods created
        ↓
slots 1 and 3 execute concurrently
        ↓
slot 2 waits queued
        ↓
first two runners finish, deregister, and their Pods are deleted
        ↓
capacity becomes available and a new ephemeral runner serves slot 2
        ↓
all three jobs succeed; all runners and Pods are deleted
        ↓
0 runner Pods
```
## Maximums, resources, and cleanup

- The read-only PowerShell monitor recorded **146** timestamped observations. It slept 2 seconds between cycles; collecting Kubernetes, Docker, and GitHub state made complete cycles approximately 4–6 seconds. Controller event order independently shows the first two Pods deleted at 09:37:31 before the third Pod was created at 09:37:32. Maximum simultaneous GitHub jobs in progress: **2**. Maximum [EphemeralRunnerSet] desired replicas: **2**. Maximum simultaneous [EphemeralRunner] objects: **2**. Maximum simultaneous runner [Pod] objects and Running Pods: **2**. The three distinct runner names above were seen sequentially, never all at once. No monitor safety-violation or command-failure line was recorded.
- Highest Minikube memory in all snapshots: **1.137 GiB / 3 GiB (37.90%)**. During two-Pod overlap, the highest observed snapshot was 1.137 GiB / 3 GiB (37.89%); during the third Pod it was 1.118 GiB / 3 GiB (37.25%). Latest read-only idle check: **861.6 MiB / 3 GiB (28.05%)**.
- No `MemoryPressure=True` or `OOMKilled` appeared in the monitor. Runner namespace events showed normal scheduling, pulling, creation, and start, with no `FailedScheduling` event. Final [Node][minikube] conditions: Ready=True, MemoryPressure=False, DiskPressure=False, PIDPressure=False.
- Final [AutoscalingRunnerSet][cherry-local] remains installed with min 0/max 2, and the listener remains Running. [EphemeralRunnerSet][cherry-local-9gswr] desired/current replicas 0; [EphemeralRunner] count 0; runner [Pod] count 0. GitHub repository runner API returned `total_count: 0` after ARC controller logged removal of runner IDs 3, 4, and 5.

The local, ignored `phase7-concurrency.log` contains the timestamped Kubernetes lists, GitHub job-state observations, node conditions, and Docker stats. `monitor-phase7.ps1` is the reusable read-only observer. Neither file contains credentials.
