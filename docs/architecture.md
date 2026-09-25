# Target architecture

    [Cluster][minikube]
    ├── [Namespace][arc-systems]
    │   ├── [Deployment][ARC Controller]
    │   └── [AutoscalingListener][generated]
    │       └── [Pod][listener]
    └── [Namespace][arc-runners]
        ├── [Secret][arc-github-auth]
        └── [AutoscalingRunnerSet][cherry-local]
            ├── [EphemeralRunnerSet][generated]
            ├── [EphemeralRunner][generated per job]
            └── [Pod][generated runner per job]

- [Cluster][minikube] is the isolated local Kubernetes cluster on the laptop.
- [Namespace][arc-systems] contains the ARC controller installation.
- [Deployment][ARC Controller] reconciles ARC custom resources and creates the components needed to serve jobs.
- [Namespace][arc-runners] contains the test scale set, authentication Secret, and transient runner resources.
- [AutoscalingRunnerSet][cherry-local] represents the repository runner capacity and enforces the configured minimum and maximum.
- [AutoscalingListener][generated] is owned by the scale set, runs in `arc-systems`, listens for GitHub Actions jobs, and requests runner capacity.
- [EphemeralRunnerSet][generated] tracks the desired number of one-job runners.
- [EphemeralRunner][generated per job] represents one short-lived registered runner.
- [Pod][generated runner per job] runs that runner and is removed after the job.

At idle, minRunners: 0 means no runner Pods. maxRunners: 2 caps concurrent runner capacity. The listener and controller remain running so they can detect new work.

No Kubernetes objects are created in Phase 1.
