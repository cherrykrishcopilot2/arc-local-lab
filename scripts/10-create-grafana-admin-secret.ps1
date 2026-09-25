<#
.SYNOPSIS
Creates the one-time local Grafana admin Kubernetes Secret.
.DESCRIPTION
Checks context minikube and refuses to replace an existing grafana-admin
Secret. Generates a password in process memory and sends the Secret through
standard input to kubectl. The password is never printed or written to a file.
.NOTES
This IS a Kubernetes write. The Secret already exists in the current lab; do
not rerun this script for dashboard login or validation.
#>
$ErrorActionPreference = 'Stop'
$command = Get-Command kubectl -ErrorAction SilentlyContinue
if ($command) { $kubectl = $command.Source }
else {
    $cache = Join-Path $HOME '.minikube\cache\windows\amd64'
    $kubectl = (Get-ChildItem -LiteralPath $cache -Filter kubectl.exe -Recurse |
        Sort-Object FullName -Descending | Select-Object -First 1).FullName
}
if (-not $kubectl) { throw 'kubectl.exe is unavailable' }
$context = & $kubectl config current-context
if ($LASTEXITCODE -ne 0 -or $context -ne 'minikube') { throw "Unsafe Kubernetes context: '$context'" }
$existing = & $kubectl get secret grafana-admin -n observability -o 'jsonpath={.metadata.name}' --ignore-not-found
if ($LASTEXITCODE -ne 0) { throw 'Secret metadata lookup failed' }
if ($existing) { throw '[Secret][grafana-admin] already exists; refusing to replace it' }

$bytes = New-Object byte[] 32
$rng = [System.Security.Cryptography.RandomNumberGenerator]::Create()
try { $rng.GetBytes($bytes) } finally { $rng.Dispose() }
$password = [Convert]::ToBase64String($bytes).TrimEnd('=').Replace('+','-').Replace('/','_')
$secret = [ordered]@{
    apiVersion = 'v1'
    kind = 'Secret'
    metadata = @{ name = 'grafana-admin'; namespace = 'observability' }
    type = 'Opaque'
    stringData = @{ 'admin-user' = 'admin'; 'admin-password' = $password }
}
try {
    $json = $secret | ConvertTo-Json -Depth 6 -Compress
    $result = $json | & $kubectl apply -f -
    if ($LASTEXITCODE -ne 0) { throw 'Secret creation failed' }
    if ($result -notmatch '^secret/grafana-admin created$') { throw 'Unexpected Secret creation result' }
    $name = & $kubectl get secret grafana-admin -n observability -o 'jsonpath={.metadata.name}'
    if ($LASTEXITCODE -ne 0 -or $name -ne 'grafana-admin') { throw 'Secret metadata validation failed' }
    Write-Output '[Secret][grafana-admin] created in [Namespace][observability]; password never printed or written to a file.'
} finally {
    $password = $null
    $json = $null
    $secret = $null
    [Array]::Clear($bytes,0,$bytes.Length)
}
