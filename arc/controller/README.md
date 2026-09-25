# ARC controller installation artifacts

This directory preserves the official `gha-runner-scale-set-controller` Helm chart version **0.14.2** used for the local `arc` release. The OCI chart digest returned by Helm was `sha256:3081ba15c41f0aa791058dedd2a7406fece24c9aeaa94956c268e5099427a452`. The extracted upstream chart was not edited.

```text
upstream/chart/gha-runner-scale-set-controller/
  GitHub-provided templates, CRDs, and defaults
                 +
../../helm/controller-values.yaml
  Local overrides (currently {})
                 ↓
helm template arc ... --include-crds
                 ↓
rendered/arc-controller-rendered.yaml
                 ↓
helm upgrade --install arc ... --namespace arc-systems --create-namespace
                 ↓
Kubernetes API → [Namespace][arc-systems]
                    → [Deployment][arc-gha-rs-controller]
                    → [Pod][arc-gha-rs-controller-674cf6b948-hdbgc]
```

The release creates [ServiceAccount][arc-gha-rs-controller] as the controller Pod's Kubernetes identity. [ClusterRole][arc-gha-rs-controller] and [ClusterRoleBinding][arc-gha-rs-controller] grant cluster-scoped permissions. [Role][arc-gha-rs-controller-listener] and [RoleBinding][arc-gha-rs-controller-listener] grant namespaced permissions for listener management. [Deployment][arc-gha-rs-controller] keeps one controller Pod running.

The four `actions.github.com` CRDs come from the chart's `crds/` directory. `rendered/arc-controller-rendered.yaml` includes them because rendering used `--include-crds`. Helm installs these CRDs separately from ordinary templates, so they do not appear in `deployed/manifest.yaml`. The namespace is created by Helm's `--create-namespace` option and is also absent from the rendered and deployed manifests.

## Files

- `upstream/chart/gha-runner-scale-set-controller/`: exact chart extracted by `helm pull --version 0.14.2`; keep its contents unchanged.
- `upstream/default-values.yaml`: complete output of `helm show values` for that pinned chart, before local overrides.
- `rendered/arc-controller-rendered.yaml`: pre-install `helm template` output for release `arc` in `arc-systems`, with CRDs included.
- `deployed/manifest.yaml`: Kubernetes manifests stored by Helm for the installed release.
- `deployed/user-values.yaml`: values explicitly supplied to Helm. It reports `null` because the local override file contains only `{}`.
- `deployed/computed-values.yaml`: chart defaults combined with local overrides.
- `deployed/helm-status.txt`: Helm's installed release status.

Controller artifacts stay here. Future runner scale set artifacts belong under `arc/runners/cherry-local/`.
