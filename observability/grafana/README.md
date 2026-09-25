# Optional Grafana dashboard: prepared, not installed

The post-Prometheus resource gate passed at about 1.09 GiB / 3 GiB Minikube usage with [Node][minikube] Ready and MemoryPressure=False. The official Grafana Community chart 13.2.5 (app 13.2.2), full defaults, minimal values, rendered manifests, and nine-panel dashboard are retained for review. No Grafana Helm release, Deployment, Pod, Service, or admin Secret was created.

The chart is configured for one Pod with 25m CPU/64Mi memory request and 150m CPU/192Mi memory limit. It references [Secret][grafana-admin] by name, uses the local [Service][prometheus-server] as its data source, and creates no broad RBAC or external ingress. The saved render has two ConfigMaps, a Service, and a Deployment; it has no Secret object or password value. `scripts/10-create-grafana-admin-secret.ps1` would generate a password in memory and send it directly to Kubernetes after checking the minikube context.

The authorization request to create that admin Secret was rejected. The script was **not executed**, and Grafana was not installed. `dashboards/arc-local-lifecycle.json` is a design artifact. Its desired-runner-count panel explicitly identifies a missing live metric, and its cleanup panel labels the late upper bound. These prepared panels were not validated in a running Grafana instance.
