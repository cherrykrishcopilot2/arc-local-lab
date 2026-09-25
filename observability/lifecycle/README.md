# ARC lifecycle correlation

`lifecycle-summary.json` is the machine-readable record of exactly one Phase 9 GitHub workflow run. Its source timestamps are UTC and `displayTimesIST` supplies IST (UTC+05:30) equivalents. The summary contains no token, authorization header, or Kubernetes Secret value.

`scripts/08-observe-arc-lifecycle.ps1` was started before dispatch but exited after a PowerShell DateTime parsing error. The error was corrected for future runs. No second workflow was dispatched. `scripts/08b-recover-arc-lifecycle.ps1` reconstructed the one run from GitHub timestamps, ARC controller/listener logs, Kubernetes Events, OpenTelemetry debug logs, and a timestamped final zero-Pod observation. `scripts/08c-send-lifecycle-otlp.ps1` submitted the non-secret summary as one OTLP log and six gauge metrics; both HTTP requests returned 200.

The queue-to-start number uses workflow creation as an approximation because the original job queue timestamp was unavailable. The cleanup observation is an **upper bound** from a late zero-Pod check after the observer failure. Controller logs put Pod deletion in the same second as job completion; the upper bound must not be presented as actual cleanup latency. Controller/Event timestamps have second precision.

The final validation script is `scripts/09-observability-validate.ps1`. Repeating the workflow requires a new explicit phase approval; do not replay Phase 9 just to improve the timing sample.
