# Run locally in an interactive PowerShell terminal. Never paste the PAT into Codex.
$ErrorActionPreference = 'Stop'

if (-not (Get-Command kubectl -ErrorAction SilentlyContinue)) {
    throw 'kubectl is not available on PATH.'
}

$context = & kubectl config current-context
if ($LASTEXITCODE -ne 0 -or ([string]$context).Trim() -cne 'minikube') {
    throw 'STOP: current Kubernetes context must equal minikube.'
}

$namespacePhase = & kubectl get namespace arc-runners -o jsonpath='{.status.phase}'
if ($LASTEXITCODE -ne 0 -or $namespacePhase -ne 'Active') {
    throw '[Namespace][arc-runners] must exist and be Active.'
}

$existingSecret = & kubectl get secret arc-github-auth -n arc-runners --ignore-not-found -o name
if ($LASTEXITCODE -ne 0) {
    throw 'Unable to check whether [Secret][arc-github-auth] already exists.'
}
if ($existingSecret) {
    throw '[Secret][arc-github-auth] already exists; refusing to overwrite it.'
}

$secureToken = $null
$plainToken = $null
$tokenBytes = $null
$encodedToken = $null
$secretObject = $null
$secretJson = $null
$bstr = [IntPtr]::Zero

try {
    $secureToken = Read-Host -Prompt 'Enter ARC GitHub PAT' -AsSecureString
    if ($null -eq $secureToken -or $secureToken.Length -eq 0) {
        throw 'No PAT was entered.'
    }

    $bstr = [Runtime.InteropServices.Marshal]::SecureStringToBSTR($secureToken)
    $plainToken = [Runtime.InteropServices.Marshal]::PtrToStringBSTR($bstr)
    $tokenBytes = [Text.Encoding]::UTF8.GetBytes($plainToken)
    $encodedToken = [Convert]::ToBase64String($tokenBytes)

    $secretObject = [ordered]@{
        apiVersion = 'v1'
        kind = 'Secret'
        metadata = [ordered]@{
            name = 'arc-github-auth'
            namespace = 'arc-runners'
        }
        type = 'Opaque'
        data = [ordered]@{
            github_token = $encodedToken
        }
    }
    $secretJson = $secretObject | ConvertTo-Json -Depth 5 -Compress

    # Recheck immediately before the Kubernetes write.
    $context = & kubectl config current-context
    if ($LASTEXITCODE -ne 0 -or ([string]$context).Trim() -cne 'minikube') {
        throw 'STOP: current Kubernetes context changed before Secret creation.'
    }

    # Pass the generated object only through stdin. Never print it or save it.
    $secretJson | & kubectl apply -f - 1>$null 2>$null
    if ($LASTEXITCODE -ne 0) {
        throw 'kubectl apply failed; Secret material was not displayed.'
    }
}
finally {
    if ($bstr -ne [IntPtr]::Zero) {
        [Runtime.InteropServices.Marshal]::ZeroFreeBSTR($bstr)
    }
    if ($null -ne $tokenBytes) {
        [Array]::Clear($tokenBytes, 0, $tokenBytes.Length)
    }
    $plainToken = $null
    $encodedToken = $null
    $secretObject = $null
    $secretJson = $null
    $secureToken = $null
}

# Metadata-only validation. Do not output the Secret's data value.
& kubectl get secret arc-github-auth -n arc-runners
if ($LASTEXITCODE -ne 0) {
    throw 'Secret creation could not be verified.'
}
$secretMetadata = $null
try {
    $secretMetadata = & kubectl get secret arc-github-auth -n arc-runners -o json | ConvertFrom-Json
    if ($LASTEXITCODE -ne 0 -or $null -eq $secretMetadata) {
        throw 'Secret metadata query failed.'
    }
    $keyNames = @($secretMetadata.data.PSObject.Properties.Name)
    if ($secretMetadata.metadata.name -cne 'arc-github-auth' -or
        $secretMetadata.metadata.namespace -cne 'arc-runners' -or
        $secretMetadata.type -cne 'Opaque' -or
        $keyNames.Count -ne 1 -or
        $keyNames[0] -cne 'github_token') {
        throw 'Secret metadata or key names do not match the expected shape.'
    }
}
finally {
    $secretMetadata = $null
}
Write-Output '[Secret][arc-github-auth] is Opaque and contains the github_token key.'
