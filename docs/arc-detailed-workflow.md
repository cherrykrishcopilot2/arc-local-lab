# Detailed local ARC workflow

Prepared 6 October 2026 IST from the workspace configuration and retained deployment evidence. This is the local `cherrykrishcopilot2/arc-local-lab` setup. The configured Minikube API endpoint `https://127.0.0.1:49986` refused connections during inspection; runtime health and current generated names were not verified. No cluster, workflow, Secret, or deployment was changed.

Notation: `[Kind][name]` identifies an object, `&lt;generated&gt;` denotes a runtime-generated suffix, solid arrows describe interactions or data flow, and dotted arrows describe configuration/ownership. File labels are relative to `C:/Users/CharanSaiM/arc-local-lab/`, except explicitly identified host/container paths. Port-forward ports are temporary script settings, not permanent listeners.

## 1. Host, provisioning, authentication, and files

```mermaid
flowchart TB
  subgraph HOST["[Host][Windows laptop] — C:/Users/CharanSaiM/arc-local-lab"]
    PINS["[File][config/versions.psd1]<br/>ARC charts 0.14.2; OTel chart 0.173.1 / app 0.160.0<br/>Prometheus chart 29.33.1 / app 3.15.0<br/>Grafana chart 13.2.5 / app 13.2.2"]
    PRE["[Scripts][00-assess.ps1; 01-prerequisites.ps1]<br/>scripts/02-minikube.ps1<br/>minikube start --profile=minikube --driver=docker<br/>--cpus=3 --memory=3072"]
    DOCKER["[Application][Docker Desktop]<br/>Linux container engine"]
    KUBE["[CLI][kubectl]<br/>[Context][minikube]<br/>Host kubeconfig: C:/Users/CharanSaiM/.kube/config<br/>Configured server: HTTPS 127.0.0.1:49986<br/>API unavailable during this inspection"]
    HC["[Helm 3 release][arc]<br/>scripts/03-install-arc-controller.ps1<br/>helm/controller-values.yaml<br/>gha-runner-scale-set-controller 0.14.2"]
    AUTH["[Script][scripts/04-create-github-auth-secret.ps1]<br/>Interactive PAT input<br/>Secret submitted through stdin<br/>Only Secret name appears in values files"]
    HR["[Helm 3 release][cherry-local]<br/>scripts/04-install-runner-scale-set.ps1<br/>helm/runner-values.yaml<br/>gha-runner-scale-set 0.14.2"]
    HO["[Helm 4 release][otel-collector]<br/>observability/otel/values.yaml<br/>Retained sidecar-era revision 10"]
    HP["[Helm release][prometheus]<br/>observability/prometheus/values.yaml"]
    HG["[Helm 4 release][grafana]<br/>observability/grafana/values.yaml<br/>Retained revision 14"]
    CHECK["[Scripts][validation]<br/>05-validate.ps1; 06-observability-preflight.ps1<br/>09-observability-validate.ps1; 11-validate-grafana.ps1<br/>10-create-grafana-admin-secret.ps1 creates admin Secret"]
    PINS -.-> PRE
    PINS -.-> HC
    PINS -.-> HR
    PINS -.-> HO
    PINS -.-> HP
    PINS -.-> HG
    PRE --> DOCKER
  end

  subgraph CLUSTER["[Cluster][minikube] — [Node][minikube]"]
    NODE["Docker driver; containerd runtime<br/>Kubernetes v1.37.0; 3 CPUs; 3072 MiB RAM<br/>Recorded node IP: 192.168.49.2<br/>Profile: C:/Users/CharanSaiM/.minikube/profiles/minikube/config.json"]
    API["[Control plane][kube-apiserver]<br/>Recorded node endpoint: 192.168.49.2:8443<br/>In-cluster API: kubernetes.default.svc:443<br/>Host mapped port can change after recreation"]
    SYS["[Namespace][arc-systems]<br/>[Deployment][arc-gha-rs-controller]<br/>Generated listener objects"]
    RUN["[Namespace][arc-runners]<br/>[Secret][arc-github-auth] — key github_token<br/>[AutoscalingRunnerSet][cherry-local]<br/>Generated runner resources<br/>[ConfigMap][runner-telemetry-code]"]
    OBS["[Namespace][observability]<br/>[Deployment][otel-collector]<br/>[Deployment][prometheus-server]<br/>[Deployment][grafana]<br/>[Secret][grafana-admin]"]
    NODE --- API
  end

  DOCKER --> NODE
  KUBE -->|"HTTPS host mapping :49986 → node :8443"| API
  HC -->|"Helm / Kubernetes API"| SYS
  AUTH -->|"Create Opaque Secret"| RUN
  HR -->|"Helm / Kubernetes API"| RUN
  HO --> OBS
  HP --> OBS
  HG --> OBS
  CHECK -->|"Read resource state / temporary port-forwards"| API
  SNAP["[Files][retained evidence]<br/>arc/controller/{rendered,deployed}/<br/>arc/runners/cherry-local/{rendered,deployed}/<br/>observability/{otel,prometheus,grafana}/{rendered,deployed}/<br/>Newer sidecar manifests: observability/runner-sidecar/deployed/<br/>Native controller snapshot: observability/arc-native/evidence/arc-controller-deployed.yaml"]
  SYS -.-> SNAP
  RUN -.-> SNAP
  OBS -.-> SNAP
```

The setup scripts are gated entry points; this diagram records their role, not a request to execute them. The host Kubernetes API mapping comes from the current kubeconfig, while the node address and port come from the retained Minikube profile. `kubernetes.default.svc:443` is the logical in-cluster Service endpoint.

## 2. GitHub demand, ARC reconciliation, job execution, and cleanup

```mermaid
flowchart TB
  subgraph GH["[External service][GitHub.com] — cherrykrishcopilot2/arc-local-lab"]
    MANUAL["[Trigger][workflow_dispatch]<br/>Manual trigger only"]
    WF["[File][.github/workflows/arc-local-test.yml]<br/>[Workflow][ARC Local Runner Validation]<br/>[Job][validate-arc-runner]<br/>runs-on: cherry-local; timeout: 10 minutes<br/>Validation step waits 15 seconds"]
    CON["[File][.github/workflows/arc-concurrency-test.yml]<br/>[Workflow][ARC Concurrency Validation]<br/>matrix slot: 1, 2, 3; max-parallel: 3<br/>Each slot waits 45 seconds"]
    QUEUE["[GitHub Actions][job queue / runner scale-set service]<br/>Select scale set named cherry-local<br/>Third concurrent job waits when capacity is 2"]
    RESULT["[GitHub Actions][job result and logs]<br/>Run ID; numeric Job ID; runner ID/name<br/>Job status, conclusion, started_at, completed_at"]
    MANUAL --> WF
    MANUAL --> CON
    WF --> QUEUE
    CON --> QUEUE
  end

  subgraph SYSTEMS["[Namespace][arc-systems]"]
    CTRL["[Deployment][arc-gha-rs-controller]<br/>[Container][manager] — /manager<br/>ghcr.io/actions/gha-runner-scale-set-controller:0.14.2<br/>[ServiceAccount][arc-gha-rs-controller]<br/>Native metrics: Pod :8080 /metrics"]
    AL["[AutoscalingListener][generated]<br/>[Pod][cherry-local-&lt;generated&gt;-listener]<br/>Historical example: cherry-local-5c548b9f-listener<br/>Long-polls GitHub scale-set messages<br/>Native metrics: Pod :8080 /metrics"]
    CRBAC["[ClusterRole/Binding][arc-gha-rs-controller]<br/>[Role/Binding][arc-gha-rs-controller-listener]<br/>Controller resource reconciliation permissions"]
    CRBAC -.-> CTRL
  end

  subgraph RUNNERS["[Namespace][arc-runners]"]
    SECRET["[Secret][arc-github-auth]<br/>github_token — value omitted<br/>Referenced by githubConfigSecret"]
    ARS["[AutoscalingRunnerSet][cherry-local]<br/>githubConfigUrl: repository URL<br/>runnerScaleSetName: cherry-local<br/>minRunners: 0; maxRunners: 2<br/>Source: helm/runner-values.yaml"]
    RBAC["[Role/Binding][cherry-local-gha-rs-manager]<br/>Binds controller SA from arc-systems<br/>[ServiceAccount][cherry-local-gha-rs-no-permission]<br/>Used by ephemeral runner Pods"]
    ERS["[EphemeralRunnerSet][cherry-local-&lt;generated&gt;]<br/>Retained sidecar-era example: cherry-local-pnptz<br/>Desired/current replicas track ephemeral capacity<br/>Listener patches desired capacity"]
    ER["[EphemeralRunner][cherry-local-&lt;set&gt;-runner-&lt;suffix&gt;]<br/>One short-lived runner identity per job"]
    POD["[Pod][cherry-local-&lt;set&gt;-runner-&lt;suffix&gt;]<br/>restartPolicy: Never<br/>One main runner + one native telemetry sidecar<br/>Runner name and Pod name are correlated externally"]
    RUNNER["[Container][runner]<br/>ghcr.io/actions/actions-runner:latest<br/>/home/runner/run.sh<br/>Receives ephemeral runner configuration<br/>Executes one GitHub Actions job"]
    SIDE["[Container][runner-telemetry]<br/>initContainer with restartPolicy: Always<br/>Python 3.13.15 Alpine, digest pinned<br/>Starts before runner; exits after runner"]
    END["[Lifecycle][job finishes]<br/>Completion hook executes<br/>Runner exits / deregisters<br/>Kubernetes terminates native sidecar<br/>ARC reconciles completed runner resources"]
    IDLE["[Idle state][scale to zero]<br/>Runner Pods: 0; EphemeralRunners: 0<br/>EphemeralRunnerSet desired/current: 0/0<br/>GitHub runner API confirms deregistration<br/>Controller/listener/observability remain"]
    SECRET -.-> ARS
    RBAC -.-> ARS
    ARS -.->|"Configuration / ownership"| ERS
    ERS -.->|"Owns generated runners"| ER
    ER -.->|"Owns job Pod"| POD
    POD --- RUNNER
    POD --- SIDE
    RUNNER --> END
    END --> IDLE
  end

  ARS -->|"Controller watches and reconciles via Kubernetes API"| CTRL
  SECRET -.->|"ARC authentication; never mounted into telemetry sidecar"| CTRL
  CTRL -->|"Create / reconcile listener"| AL
  CTRL -->|"Create / reconcile runner set and runner Pods"| ERS
  CTRL --> ER
  AL -->|"Outbound HTTPS :443 — scale-set long poll"| QUEUE
  QUEUE -->|"Demand returned on outbound connection"| AL
  AL -->|"Patch EphemeralRunnerSet replicas via Kubernetes API"| ERS
  RUNNER -->|"Outbound HTTPS :443 — job session, logs and result"| RESULT
  RESULT -->|"Job completion reflected in ARC / runner state"| END
```

ARC resources are not Kubernetes `Job` objects. The workflow YAML job is executed by an ephemeral runner Pod. Both ARC and runner connections to GitHub are outbound; queue delivery is a response on the listener's connection. The diagram groups GitHub Actions endpoints logically; exact runtime DNS endpoints are not retained here. Pod suffixes and the runner-set suffix change across rollouts.

The sidecar template is retained as deployed, but the latest artifact-support source is ahead of the saved ConfigMap. Diagram 4 explicitly marks that discrepancy.

## 3. Collection, processing, storage, and Grafana ports

```mermaid
flowchart LR
  subgraph SOURCES["[Sources][ARC, Kubernetes, host observer, runner]"]
    C["[Pod][ARC controller]<br/>arc-systems; :8080 /metrics<br/>gha_controller_* ephemeral-runner gauges"]
    L["[Pod][ARC listener]<br/>arc-systems; :8080 /metrics<br/>gha_desired_runners; gha_registered_runners<br/>gha_started_jobs_total; gha_completed_jobs_total<br/>Startup / execution histograms"]
    API["[Kubernetes API][kubernetes.default.svc]<br/>HTTPS :443<br/>Pod metadata, cluster state, Events"]
    KL["[Node][minikube kubelet]<br/>HTTPS node-IP :10250<br/>Pod/container CPU and memory<br/>ServiceAccount authentication<br/>Local insecure_skip_verify: true"]
    HOST["[Process][PowerShell observer]<br/>scripts/08f-job-runner-correlation.ps1<br/>scripts/08d-brd-arc-telemetry.ps1<br/>Custom lifecycle/correlation OTLP"]
    SIDE["[Container][runner-telemetry]<br/>OTLP/HTTP logs, metrics, derived traces<br/>http://otel-collector.observability.svc.cluster.local:4318<br/>/v1/logs; /v1/metrics; /v1/traces"]
  end

  subgraph OBS["[Namespace][observability]"]
    SVC["[Service][otel-collector] — ClusterIP<br/>4317 → Pod 4317: OTLP/gRPC<br/>4318 → Pod 4318: OTLP/HTTP<br/>8889 → Pod 8889: exported metrics"]
    subgraph OTEL["[Deployment][otel-collector] — one replica; contrib 0.160.0"]
      NATIVE["[Receiver][prometheus/arc-native]<br/>Pod discovery only in arc-systems<br/>Components: controller-manager / runner-scale-set-listener<br/>Port name: metrics; phase: Running<br/>Scrape every 10 seconds"]
      K8S["[Receivers][k8s_cluster; k8s_events]<br/>Cluster metrics every 10 seconds<br/>Kubernetes Events → logs"]
      KUBELET["[Receiver][kubeletstats]<br/>Collect every 20 seconds"]
      OTLP["[Receiver][otlp]<br/>0.0.0.0:4317 / 0.0.0.0:4318"]
      SELF["[Collector internal telemetry][Pod :8888 /metrics]<br/>[Receiver][prometheus] self-scrape every 10 seconds"]
      PROC["[Processors][k8s_attributes → memory_limiter → batch]<br/>Pod association: IP / UID / connection<br/>Memory check every 5 seconds<br/>80 percent limit; 25 percent spike allowance"]
      MET["[Pipeline][metrics]<br/>otlp + prometheus + prometheus/arc-native<br/>+ k8s_cluster + kubeletstats"]
      LOG["[Pipeline][logs]<br/>otlp + k8s_events"]
      TRACE["[Pipeline][traces]<br/>otlp — derived operational spans"]
      EXP["[Exporter][prometheus]<br/>0.0.0.0:8889 /metrics<br/>Processed numeric metrics"]
      DEBUG["[Exporter][debug]<br/>Basic verbosity → Collector stdout<br/>Logs / traces have no durable search backend"]
      HEALTH["[Extension][health_check]<br/>Pod-IP :13133<br/>Readiness / liveness"]
      NATIVE --> PROC
      K8S --> PROC
      KUBELET --> PROC
      OTLP --> PROC
      SELF --> PROC
      PROC --> MET
      PROC --> LOG
      PROC --> TRACE
      MET --> EXP
      MET --> DEBUG
      LOG --> DEBUG
      TRACE --> DEBUG
    end
    PC["[ConfigMap][otel-collector]<br/>relay configuration<br/>Source: observability/otel/values.yaml<br/>Mount: /conf/relay.yaml"]
    RBAC["[ServiceAccount][otel-collector]<br/>[ClusterRole/Binding][otel-collector]<br/>Read-only Kubernetes telemetry access"]
    PS["[Service][prometheus-server]<br/>HTTP :80 → Pod :9090<br/>prometheus-server.observability.svc.cluster.local"]
    PROM["[Deployment][prometheus-server]<br/>Prometheus 3.15.0; one replica<br/>Scrapes otel-collector:8889 every 15 seconds<br/>TSDB /data on emptyDir<br/>Retention: 2 hours / 100 MB"]
    PCM["[ConfigMap][prometheus-server]<br/>Source: observability/prometheus/values.yaml<br/>Mount: /etc/config/prometheus.yml"]
    GS["[Service][grafana]<br/>HTTP :80 → Pod :3000<br/>grafana.observability.svc.cluster.local"]
    GRAF["[Deployment][grafana]<br/>Grafana 13.2.2; one replica<br/>[Datasource][Prometheus] — uid prometheus<br/>URL: http://prometheus-server.observability.svc.cluster.local<br/>Proxy access; dashboard refresh every 15 seconds"]
    GCM["[ConfigMaps][grafana; grafana-dashboards-default]<br/>observability/grafana/values.yaml<br/>dashboards/arc-local-lifecycle.json — 63 panels<br/>dashboards/arc-job-runner-explorer.json — 17 panels<br/>Datasource and dashboard file provisioning"]
    ADM["[Secret][grafana-admin]<br/>Keys: admin-user; admin-password"]
    PC -.-> OTEL
    RBAC -.-> OTEL
    PCM -.-> PROM
    EXP -->|"Exposed through Collector Service :8889"| SVC
    SVC -->|"HTTP GET /metrics, Prometheus initiated"| PROM
    PS --> PROM
    GRAF -->|"PromQL /api/v1/query or query_range, HTTP :80"| PS
    GS --> GRAF
    GCM -.-> GRAF
    ADM -.-> GRAF
  end

  C -->|"OTel pulls HTTP :8080 /metrics"| NATIVE
  L -->|"OTel pulls HTTP :8080 /metrics"| NATIVE
  API -->|"List/watch via HTTPS :443"| K8S
  API -->|"Metadata list/watch"| PROC
  KL -->|"OTel pulls authenticated HTTPS :10250"| KUBELET
  SIDE -->|"Cluster DNS / TCP :4318"| SVC
  SVC -->|"OTLP ingress ports 4317 / 4318"| OTLP
  HOST -->|"Local :14319 watcher or :14318 BRD → port-forward :4318"| SVC
  BROWSER["[Browser][local Grafana UI]<br/>http://127.0.0.1:13000<br/>Temporary localhost-only kubectl port-forward<br/>scripts/11-validate-grafana.ps1 default"]
  BROWSER -->|"Host :13000 → Service :80 → Pod :3000"| GS
```

Arrows on scrape edges show data direction; the edge labels state who initiates each pull. The three pipeline boxes describe signal routing after their shared processor chain, not a broadcast of every signal into every pipeline. `8888` is Collector self-telemetry; `8889` is the downstream metrics exporter. The Collector Service exposes `4317`, `4318`, and `8889`; its health and self-telemetry ports are Pod endpoints.

Grafana and Prometheus Services expose port `80`, despite their application ports being `3000` and `9090`. Grafana's retained Pod spec also declares `9094/TCP`, `9094/UDP` for gossip and `6060/TCP` for profiling; these are not exposed by its Service and are not used in the dashboard data path. Prometheus persistence and Grafana persistence are disabled. Alertmanager, kube-state-metrics, node-exporter, and Pushgateway are disabled in the local Prometheus values.

## 4. Inside one runner Pod: hooks, files, sidecar, and artifact timing

```mermaid
flowchart TB
  SRC["[Directory][observability/runner-sidecar/]<br/>agent.py; artifact_store.py<br/>job-started.sh; job-completed.sh; hook-event.js<br/>artifact-snapshot.js"]
  CM["[ConfigMap][runner-telemetry-code] — arc-runners<br/>Saved runner-telemetry-configmap.yaml contains only:<br/>agent.py; hook-event.js; job-started.sh; job-completed.sh<br/>Saved snapshot predates artifact support"]
  GAP["[Packaging gap][latest source vs saved ConfigMap]<br/>Latest agent.py imports artifact_store.py<br/>Workflow invokes artifact-snapshot.js<br/>Both additional files are absent from saved ConfigMap<br/>Latest artifact path is not proven installed"]
  SRC -.->|"Source for generated ConfigMap"| CM
  SRC -.-> GAP
  CM -.-> GAP

  subgraph POD["[Pod][cherry-local-&lt;set&gt;-runner-&lt;suffix&gt;] — arc-runners"]
    CODE["[Volume][runner-telemetry-code]<br/>ConfigMap → /opt/runner-telemetry<br/>Read-only; mode 0555"]
    RUNNER["[Container][runner]<br/>/home/runner/run.sh<br/>Bundled Node: /home/runner/externals/node24/bin/node"]
    START["[Hook][ACTIONS_RUNNER_HOOK_JOB_STARTED]<br/>/opt/runner-telemetry/job-started.sh<br/>Node hook-event.js job.started"]
    STEPS["[Workflow steps][validate-arc-runner]<br/>Validation → prepare safe snapshot → upload artifact<br/>Preparation / upload: always(), continue-on-error"]
    COMPLETE["[Hook][ACTIONS_RUNNER_HOOK_JOB_COMPLETED]<br/>/opt/runner-telemetry/job-completed.sh<br/>Node hook-event.js job.completed<br/>Runs after workflow artifact-upload step"]
    INBOX["[Volume][runner-telemetry] — emptyDir<br/>/var/run/runner-telemetry/events/*.json<br/>Hook writes temporary file → atomic rename<br/>Raw inbox is never uploaded"]
    DIAG["[Volume][runner-diagnostics] — emptyDir<br/>/home/runner/_diag<br/>Runner writes; sidecar mounts read-only<br/>Raw diagnostics are never uploaded"]
    AGENT["[Native sidecar][runner-telemetry]<br/>python3 -u /opt/runner-telemetry/agent.py<br/>Poll shared files every 1 second<br/>25m CPU / 32Mi request; 100m CPU / 128Mi limit<br/>UID/GID 1001; read-only root filesystem<br/>No GitHub API or Kubernetes API calls"]
    DOWN["[Downward API][Pod identity]<br/>POD_NAME; POD_UID; POD_NAMESPACE; NODE_NAME<br/>ARC_SCALE_SET=cherry-local"]
    SIGNALS["[Signals][OTLP/HTTP]<br/>runner.telemetry.started; runner.job.started/completed<br/>Allowlisted diagnostic phrases<br/>runner.telemetry.events → normalized counter<br/>runner.job.lifecycle → derived trace"]
    SAFE["[Files][artifact-safe live staging]<br/>/var/run/runner-telemetry/artifacts/<br/>manifest.json<br/>events/telemetry-started.json; events/job-started.json<br/>diagnostics/runner-sanitized.log; worker-sanitized.log<br/>sidecar/runner-telemetry.log"]
    FREEZE["[Script][artifact-snapshot.js]<br/>Second credential scan; named files only<br/>Atomic frozen snapshot: artifacts/upload/<br/>manifest.artifact_snapshot_cutoff set<br/>manifest.completion_hook_included=false"]
    STOP["[Shutdown][runner exits → sidecar SIGTERM]<br/>One final bounded scan / flush<br/>Pod deletion destroys emptyDir contents"]
    CODE -.-> RUNNER
    CODE -.-> AGENT
    RUNNER --> START
    START --> STEPS
    STEPS --> COMPLETE
    START -->|"Atomic local JSON; hook does not wait on network"| INBOX
    COMPLETE --> INBOX
    RUNNER --> DIAG
    INBOX --> AGENT
    DIAG -->|"Only fixed allowlisted phrases"| AGENT
    DOWN -.-> AGENT
    AGENT --> SIGNALS
    AGENT -->|"Latest source design; requires artifact_store.py"| SAFE
    SAFE --> FREEZE
    STEPS -->|"Before completion hook; requires snapshot script in mount"| FREEZE
    COMPLETE --> STOP
  end

  CM -.-> CODE
  SIGNALS -->|"HTTP :4318 /v1/logs, /v1/metrics, /v1/traces"| OTEL["[Service][otel-collector]<br/>observability namespace"]
  FREEZE -->|"Upload over outbound HTTPS :443"| UPLOAD["[Action][actions/upload-artifact v7.0.1]<br/>Pinned commit: 043fb46d1a93c77aae656e7c1c64a875d1fc6a0a<br/>Artifact: runner-telemetry-&lt;run-id&gt;-attempt-&lt;attempt&gt;<br/>Retention: 7 days"]
  GAP -.->|"Deployment verification needed before relying on this path"| SAFE
```

The artifact cutoff precedes the real completion hook; it cannot reliably include true job-completed telemetry. The completion hook still feeds OTel afterward. The sidecar cannot prove its own Pod deletion. Numeric GitHub Job ID is obtained by the external correlator; `GITHUB_JOB` inside the hook is only the YAML job key.

The saved ConfigMap bundles an older `agent.py` plus three hook files. Therefore its old agent is not evidence that the newer artifact-aware source is installed. The two newer helper files exist in the workspace, but their deployment could not be verified while the API was unavailable. Phase 9J live hook/transport/resource/cleanup proof remains pending in the retained phase record.

## 5. External correlation, evidence files, and cleanup truth

```mermaid
flowchart TB
  WATCH["[Host process][scripts/08f-job-runner-correlation.ps1]<br/>-Watch -OneWorkflow -PollSeconds 3<br/>Baseline old runs → READY FOR NEXT WORKFLOW<br/>Observes a later manual dispatch; does not trigger it"]
  GHA["[GitHub API][gh api over HTTPS :443]<br/>repos/cherrykrishcopilot2/arc-local-lab/actions/runs<br/>.../actions/runs/&lt;run-id&gt;/jobs<br/>.../actions/runners<br/>GitHub CLI authentication is separate from ARC PAT"]
  K8S["[Kubernetes API][kubectl, context minikube]<br/>Read AutoscalingRunnerSet cherry-local<br/>Read EphemeralRunnerSets / EphemeralRunners / runner Pods<br/>Host configured API port: 49986"]
  MATCH["[Correlation rule][exact observed identity match]<br/>GitHub job.runner_name = observed EphemeralRunner.name<br/>= observed runner Pod.name<br/>Job ID / run ID / runner ID come from GitHub API<br/>Missing identity remains unknown"]
  FILES["[Files][observability/job-correlation/]<br/>correlation.json — historical bounded record<br/>live-correlation.json — changing live record<br/>live-events-<UTC timestamp>.jsonl — lifecycle events<br/>live-samples-<UTC timestamp>.csv — sampled state"]
  GAUGE["[OTLP gauge][arc.job.runner.info]<br/>Local :14319 → otel-collector Service :4318<br/>/v1/metrics<br/>LOCAL POC: bounded unique job/run/runner/Pod labels<br/>snapshot version changes as lifecycle changes"]
  PIPE["[Metric path][OTel → Prometheus]<br/>Processed exporter :8889 → scrape every 15 seconds<br/>Normalized metric: arc_job_runner_info"]
  EXPLORER["[Grafana dashboard][arc-job-runner-explorer]<br/>17 panels; 4 variables; refresh 15 seconds<br/>Select Job ID → proven runner Pod → kubelet CPU/memory<br/>Historical one-shot lookup: last_over_time(...[2h])<br/>Latest snapshot selected per Job ID"]
  CHECK["[Cleanup verification][external observations]<br/>GitHub job status completed<br/>Runner Pods = 0; EphemeralRunners = 0<br/>EphemeralRunnerSet desired/current = 0/0<br/>AutoscalingRunnerSet currentRunners = 0<br/>Then GitHub runner API count = 0"]
  CLEAN["[Record][cleanup_state=CLEAN]<br/>Observed after external verification<br/>Exact deletion timestamp may remain unknown"]
  NATIVE["[Native metric][gha_registered_runners]<br/>Listener-reported diagnostic<br/>Historical stale value 1 existed while actual runners were 0<br/>Never use this gauge alone as cleanup proof"]
  OPERATIONS["[Grafana dashboard][arc-local-lifecycle]<br/>63 panels / 11 sections<br/>Cleanup codes: 0 CLEAN; 1 ACTIVE<br/>2 INCONSISTENT / ARC REPORT; 3 UNKNOWN<br/>Absent/stale required telemetry → UNKNOWN<br/>GitHub API is external corroboration, not a continuous dashboard source"]
  OBSERVER["[Read-only native observer][scripts/13-observe-arc-native.ps1]<br/>Default 5-second samples; 180-second window<br/>Kubernetes Pod proxy → controller/listener :8080 /metrics<br/>CSV: observability/arc-native/evidence/native-live-samples.csv"]
  WATCH -->|"Poll approximately every 3 seconds"| GHA
  WATCH --> K8S
  GHA --> MATCH
  K8S --> MATCH
  MATCH --> FILES
  MATCH --> GAUGE
  GAUGE --> PIPE
  PIPE --> EXPLORER
  GHA --> CHECK
  K8S --> CHECK
  CHECK --> CLEAN
  CLEAN --> FILES
  CLEAN --> GAUGE
  NATIVE --> OPERATIONS
  PIPE --> OPERATIONS
  K8S --> OBSERVER
```

The watcher, ARC scrape, Prometheus scrape, and dashboard refresh run at different intervals. A 3-second watcher does not imply a 3-second dashboard update. Kubelet metrics are collected every 20 seconds; short runner lifetimes can leave sparse resource samples. Exact queue wait is not established by these files; job-created-to-started is only a proxy. Unique job labels are a bounded local POC design. Correlation expires with retention or restarts and is not a durable identity store.

## Port and endpoint reference

| Component / route | Ports and protocol | Scope / evidence |
|---|---|---|
| Host → Kubernetes API | `127.0.0.1:49986` HTTPS → recorded node `192.168.49.2:8443` | Current kubeconfig + Minikube profile; host endpoint refused connections during inspection |
| In-cluster Kubernetes API | `kubernetes.default.svc:443` HTTPS | Logical Kubernetes Service endpoint; read/list/watch and reconciliation |
| GitHub Actions / GitHub API / artifacts | Outbound HTTPS `443` | ARC listener, controller, runner, upload action, and host `gh` API; endpoint hosts vary by service |
| ARC controller metrics | Pod `8080/TCP`, `/metrics` | Internal Pod endpoint; no public ARC metrics Service added |
| ARC listener metrics | Pod `8080/TCP`, `/metrics` | Internal generated Pod endpoint |
| Native metrics checks | `127.0.0.1:18080 → controller:8080`; `18081 → listener:8080` | Temporary historical validation forwards |
| OTel OTLP/gRPC | Service `4317 → Pod 4317/TCP` | Configured receiver; sidecar uses HTTP instead |
| OTel OTLP/HTTP | Service `4318 → Pod 4318/TCP` | `/v1/logs`, `/v1/metrics`, `/v1/traces` |
| Host OTel tests / lifecycle replay | Local `4318 → Service 4318` | `07-send-otel-test.ps1` default; `08c-send-lifecycle-otlp.ps1` |
| Host BRD custom telemetry | Local `14318 → Service 4318` | `08d-brd-arc-telemetry.ps1` |
| Host job correlation | Local `14319 → Service 4318` | `08f-job-runner-correlation.ps1` watch and emit modes |
| Collector self-telemetry | Pod `8888/TCP`, `/metrics` | Self-scraped every 10 s; not Collector Service exporter port |
| Collector processed metric export | Service `8889 → Pod 8889/TCP`, `/metrics` | Prometheus scrape target every 15 s |
| Collector health | Pod `13133/TCP` | `health_check`; readiness/liveness; not a Service port |
| Kubelet telemetry | Node `10250/TCP`, HTTPS | ServiceAccount-authenticated stats; local certificate verification workaround |
| Prometheus API / UI | Service `80 → Pod 9090/TCP` | Datasource URL defaults to HTTP port 80; optional local forwards are chosen separately |
| Grafana UI / API | Service `80 → Pod 3000/TCP` | Validator default local `13000 → Service 80`; local port override supported |
| Grafana additional declared Pod ports | `9094/TCP`, `9094/UDP`, `6060/TCP` | Gossip/profiling declarations; no Service exposure in retained manifest |

## Important file map

| Role | Workspace files |
|---|---|
| Version pins | `config/versions.psd1` |
| Controller settings | `helm/controller-values.yaml`; newer metrics snapshot `observability/arc-native/evidence/arc-controller-deployed.yaml` |
| Runner scale set and sidecar template | `helm/runner-values.yaml`; `observability/runner-sidecar/deployed/runner-manifest.yaml` |
| Manual workflow | `.github/workflows/arc-local-test.yml` is the latest workspace source; `workflows/arc-local-test.yml` is an older retained source copy |
| Concurrency workflow | `.github/workflows/arc-concurrency-test.yml` |
| Sidecar and hooks | `observability/runner-sidecar/agent.py`, `job-started.sh`, `job-completed.sh`, `hook-event.js` |
| Artifact support and packaging gap | `observability/runner-sidecar/artifact_store.py`, `artifact-snapshot.js`, `runner-telemetry-configmap.yaml` |
| OTel configuration | `observability/otel/values.yaml`; newer effective snapshot `observability/runner-sidecar/deployed/otel-manifest.yaml` |
| Prometheus configuration | `observability/prometheus/values.yaml`, `deployed/manifest.yaml` |
| Grafana provisioning | `observability/grafana/values.yaml`, `deployed/manifest.yaml`, `dashboards/arc-local-lifecycle.json`, `dashboards/arc-job-runner-explorer.json` |
| Original lifecycle observation | `scripts/08-observe-arc-lifecycle.ps1`, `08b-recover-arc-lifecycle.ps1`, `08c-send-lifecycle-otlp.ps1`; `observability/lifecycle/lifecycle-summary.json` |
| BRD telemetry / dashboard generation | `scripts/08d-brd-arc-telemetry.ps1`, `08e-build-brd-dashboard.ps1` |
| Job correlation / Explorer generation | `scripts/08f-job-runner-correlation.ps1`, `08g-build-job-runner-dashboard.ps1`; `observability/job-correlation/` |
| Native metric evidence | `scripts/13-observe-arc-native.ps1`; `observability/arc-native/evidence/` |
| Signal identity and limits | `docs/observability/runner-telemetry-identity-contract.md`, `runner-telemetry-sidecar.md`, `arc-native-metrics.md` |
| Progress and deployment history | `docs/phase-status.md`; `docs/phase-traceability/phase-09-observability/README.md` |

Phase 8 cleanup/rebuild is deferred. Local logs and traces end at Collector debug output; no durable log or trace backend is installed. Sidecar artifact support and its live validation are not established by the saved deployment evidence. Existing historical runner lifecycle tests succeeded, but that does not establish the newest sidecar/artifact path.
