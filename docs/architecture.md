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

## Phase 9 observability extension

```text
GitHub workflow -> ARC listener -> [Pod][ephemeral runner]
       |                              |
       | GitHub run/job timestamps     | Kubernetes metrics and Events
       v                              v
 PowerShell lifecycle observer -> [Deployment][otel-collector]
                 OTLP/HTTP             |
                                       v
                              Collector processors
                                       |
                                       v
                                debug exporter
                                       |
                                       +-> [Deployment][prometheus-server] (installed)
                                       +-> Grafana (Helm revision 2 failed; Deployment 0/1)
```

[Namespace][observability] contains the Collector. [Deployment][otel-collector] runs one Collector [Pod][otel-collector]. [ServiceAccount][otel-collector] and a read-only [ClusterRole]/[ClusterRoleBinding] allow Kubernetes telemetry collection. [ConfigMap][otel-collector] holds the pipeline configuration. [Service][otel-collector] exposes cluster-local OTLP and, when enabled, the processed metrics endpoint. The PowerShell observer maps one GitHub job to its ARC runner and Pod, then submits non-secret lifecycle data through OTLP.

Phase 8 cleanup/rebuild is deferred. No Azure or AKS resource is part of this local architecture.

Prometheus stores the Collector's exported Kubernetes metrics in ephemeral local storage. The initial Grafana Secret request was rejected, but the Secret was created later. Grafana Helm revisions 1 and 2 then failed: Pods were OOMKilled under the deployed 192Mi limit. A 512Mi local correction is prepared but has not been deployed because the post-resume Windows RAM gate failed. The dashboard remains an unvalidated design artifact.
