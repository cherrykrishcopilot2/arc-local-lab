# Phase traceability
Status: Executed / Passed
Purpose: Record actual execution history separately from approved prompts and status.

## Approved Prompt

```text
TRACEABILITY DOCUMENTATION REQUIREMENT

Add a dedicated execution-traceability area to the repository.

This is separate from:

prompts/

and:

docs/phase-status.md


Purpose:

prompts/
records WHAT was approved/instructed.

docs/phase-status.md
records high-level phase status.

docs/phase-traceability/
must record WHAT ACTUALLY HAPPENED during execution.


==================================================
CREATE TRACEABILITY STRUCTURE
==================================================

Create:

docs/phase-traceability/


Create:

docs/phase-traceability/README.md


For each phase that has actually been executed, create:

docs/phase-traceability/
├── phase-00-assessment/
│   └── README.md
│
├── phase-01-workspace/
│   └── README.md
│
├── phase-02-minikube/
│   └── README.md
│
├── phase-03-arc-controller/
│   └── README.md
│
├── phase-04-github-auth/
│   └── README.md
│
├── phase-05-runner-scale-set/
│   └── README.md
│
├── phase-06-runner-lifecycle/
│   └── README.md
│
├── phase-07-concurrency/
│   └── README.md
│
└── phase-09-observability/
    └── README.md


DO NOT create:

phase-08-cleanup-rebuild

because Phase 8 has not been executed.


Do not create folders for future phases that have not started.


==================================================
TRACEABILITY INDEX
==================================================

Create:

docs/phase-traceability/README.md


It must contain a chronological table with:

Phase

Phase name

Execution status

Primary goal

Traceability document

Approved prompt reference

Primary validation evidence

Git commit(s)


Example conceptually:

Phase 6
Runner Lifecycle
PASS
Prove 0 -> 1 -> 0
phase-06-runner-lifecycle/README.md
../../prompts/09-phase-6-runner-validation.md
../../arc/runners/cherry-local/validation/README.md
<commit>


Phase 7
Concurrency
PASS
Prove maxRunners=2
phase-07-concurrency/README.md
../../prompts/10-phase-7-concurrency.md
../../arc/runners/cherry-local/validation/phase7-concurrency.md
<commit>


==================================================
EACH PHASE README FORMAT
==================================================

Every:

docs/phase-traceability/phase-XX-*/README.md

must follow this structure.


# Phase XX - <Phase Name>


## Status

PASS / FAIL / PARTIAL / IN PROGRESS


## Goal

State the actual phase objective.


## Starting State

Record relevant state before execution.

Examples:

Kubernetes context

cluster state

Helm releases

existing Kubernetes resources

resource usage

previous phase dependency


## Approved Prompt(s)

Link to the actual prompt file(s) under:

prompts/


Do not duplicate the entire prompt.

Link to it.


## Execution Summary

Describe chronologically what Codex actually did.

This must reflect REAL execution.

Do not rewrite the approved plan as though every planned step happened.


## Commands Executed

Record important PowerShell commands actually executed.

For each important command document:

Command

Purpose

Actual result


Do not include credentials.


## Files Created

Record repository files created during the phase.


## Files Modified

Record repository files modified during the phase.


## Kubernetes Objects Created

Use the learning notation:

[Namespace][name]

[Deployment][name]

[Pod][name]

[ServiceAccount][name]

[Secret][name]

[AutoscalingRunnerSet][name]

[AutoscalingListener][name]

[EphemeralRunnerSet][name]

[EphemeralRunner][name]

[Service][name]

[ConfigMap][name]

[ClusterRole][name]

[ClusterRoleBinding][name]

[NetworkPolicy][name]

etc.


If none:

state:

None


## Kubernetes Objects Modified

Document objects changed during the phase.


## Helm Changes

Document:

Helm client version

chart

chart version

app version

release name

namespace

revision

install/upgrade result


If Helm was not used:

state:

Not applicable


## Problems Encountered

For every meaningful failure document:

What failed

Observed error

Why it failed

Impact


Do not hide failures.


## Troubleshooting Performed

Document how Codex investigated each problem.


Examples:

kubectl describe

kubectl logs

kubectl events

helm template

docker stats

GitHub CLI

configuration inspection


## Fixes Applied

Document the exact correction.

Explain WHY it fixed the issue.


## Validation Performed

Document the checks that proved the phase result.


## Evidence

Link to existing repository evidence rather than duplicating large logs.


Examples:

validation Markdown

rendered manifests

deployed manifests

Helm status

workflow YAML

lifecycle summary

dashboard definition


Do not commit large runtime logs purely for traceability.


## Resource Observations

Where applicable record:

Windows available RAM

Minikube memory

CPU

Pod resource usage

MemoryPressure

OOM events


Clearly label values as:

observed local-lab measurements

not production sizing.


## Security Validation

Record:

credential scan

Secret handling

authentication approach

whether any credential exposure occurred

how it was handled


Never include actual credentials.


## Git History

Record relevant:

commit SHA

commit message

push result


If multiple commits belong to the phase:

record all relevant commits.


## Final State

Record the actual resulting architecture/state after the phase.


## Result

PASS / FAIL / PARTIAL


Explain why.


## Known Gaps

Document anything the phase did NOT prove.


## Honeywell Translation

Explain briefly:

What mechanism demonstrated locally

What the Honeywell equivalent would be

What stays the same

What changes


## Next Phase

Record the actual planned next phase.


==================================================
BACKFILL RULE FOR PHASES 0-7
==================================================

Backfill earlier phase traceability ONLY from evidence already present in:

prompts/

docs/

arc/

helm/

scripts/

workflows/

.github/workflows/

Git history

retained validation artifacts


Do NOT invent historical commands or results.


If exact information is unavailable:

write:

Not captured in retained evidence.


Do NOT guess.


==================================================
PHASE 9 TRACEABILITY
==================================================

Create:

docs/phase-traceability/phase-09-observability/README.md


This document must be especially detailed because Phase 9 has had
multiple troubleshooting steps.


Record chronologically:

1. Phase 9 resource gate

2. ARC telemetry discovery

3. controller/listener metrics endpoint discovery result

4. Helm 4 side-by-side installation

5. Helm 3 retained for ARC

6. Helm 4 used for observability

7. OTel chart selection

8. OTel chart/app versions

9. initial render failure caused by traces pipeline references

10. correction to the Collector configuration

11. Collector installation

12. [Namespace][observability]

13. [Deployment][otel-collector]

14. RBAC created

15. kubelet TLS verification problem

16. Minikube-specific insecure_skip_verify workaround

17. why that workaround is acceptable ONLY for this local lab

18. Kubernetes metrics proof

19. Kubernetes Events proof

20. Kubernetes metadata proof

21. kubelet Pod/container metric proof

22. OTLP port-forward issue

23. OTLP receiver binding correction

24. synthetic OTLP log success

25. synthetic OTLP metric success

26. ARC lifecycle observer creation

27. workflow run 36133604807

28. observer timestamp parsing failure

29. decision NOT to trigger a second workflow

30. recovery of the same run using:
    GitHub
    ARC logs
    Kubernetes Events
    OTel telemetry

31. lifecycle telemetry sent to Collector

32. measured lifecycle timings

33. precise-vs-approximate timing limitations

34. Prometheus exporter issue with initial Collector image

35. switch to the official contrib Collector image

36. Prometheus installation

37. Prometheus chart/app versions

38. successful Prometheus query evidence

39. Grafana chart preparation

40. initial Grafana Secret approval rejection

41. later Grafana Secret creation

42. Grafana startup failures

43. Grafana OOMKilled at 192Mi

44. planned/retried 512Mi local limit

45. final Grafana outcome

46. final resource usage

47. credential scan

48. Git commits


Use IST for human-readable times.

If machine timestamps are UTC:

label them clearly and optionally include IST conversion.


==================================================
TRACEABILITY MUST NOT BECOME A SECRET STORE
==================================================

Never include:

GitHub PAT

Grafana admin password

Kubernetes Secret value

authorization header

kubeconfig credential

private key

session token


Only record Secret metadata such as:

[Secret][grafana-admin]
exists

or:

[Secret][arc-github-auth]
Opaque
1 key


Do not record values.


==================================================
TRACEABILITY MUST NOT DUPLICATE GENERATED ARTIFACTS
==================================================

Do not paste entire:

Helm manifests

large logs

chart defaults

workflow logs


Instead link to the retained artifact.


Example:

Rendered OTel manifest:

../../../observability/otel/rendered/otel-rendered.yaml


Validation evidence:

../../../observability/otel/evidence/lifecycle-validation.md


==================================================
FUTURE PHASE RULE
==================================================

From now onward:

WHEN A NEW PHASE STARTS

create:

docs/phase-traceability/phase-XX-<name>/README.md


Set:

Status: IN PROGRESS


Update the document DURING execution when meaningful events occur.


At the end:

update:

Status

Validation

Final State

Git commits

Known Gaps

Honeywell Translation

Next Phase


This becomes a mandatory completion criterion for every future phase.


A phase cannot be considered fully documented until:

prompt exists

phase-status is updated

traceability README is updated


==================================================
ROOT DOCUMENTATION LINK
==================================================

Add a section to the repository root:

README.md


Called:

Phase Traceability


Link to:

docs/phase-traceability/README.md


Explain:

prompts/
contains approved instructions

docs/phase-traceability/
contains actual execution history

docs/phase-status.md
contains summarized status


==================================================
SECURITY CHECK
==================================================

After creating/backfilling traceability:

scan all new documentation for:

credential-like values

tokens

passwords

authorization headers

private keys


Do not print real secrets.


If a real credential is found:

STOP.

Do not commit.


==================================================
GIT
==================================================

Review:

git status

git diff

git diff --check


Commit only non-secret documentation.


If performed together with the current Grafana Phase 9 continuation:

it may be included in the Phase 9 completion commit.


Otherwise use:

git commit -m "Add phase execution traceability documentation"


Push.


Report commit SHA.


==================================================
FINAL REPORT
==================================================

Report:

TRACEABILITY DOCUMENTATION:
PASS / FAIL


Include:

1. Traceability root path

2. Traceability index

3. Phase folders created

4. Phases successfully backfilled

5. Any historical information marked Not captured

6. Phase 9 traceability status

7. Root README link

8. Credential scan result

9. Git commit SHA

10. Push result
```

## Result

Phase 0–7 and Phase 9 execution traceability documents were backfilled from retained evidence. The earlier Grafana RAM gate failure and the later successful Helm revision 4 are both recorded. Phase 8 remains unexecuted and has no traceability folder.
