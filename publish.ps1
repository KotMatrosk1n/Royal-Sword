[CmdletBinding(SupportsShouldProcess, ConfirmImpact = 'Medium')]
param(
    [Parameter(Mandatory)][string]$InputDirectory,
    [Parameter(Mandatory)][ValidatePattern('^[a-z0-9][a-z0-9.-]{1,61}[a-z0-9]$')][string]$Bucket,
    [Parameter(Mandatory)][ValidateSet('Game','Manager')][string]$Channel,
    [uri]$EndpointUrl
)
$ErrorActionPreference = 'Stop'
if ($EndpointUrl -and $EndpointUrl.Scheme -ne 'https') { throw 'The object-storage endpoint must use HTTPS.' }
$base = (Resolve-Path -LiteralPath $InputDirectory).Path
$immutable = if ($Channel -eq 'Game') { '^(game/(?:objects|bundles)/[a-f0-9]{64}|game/releases/[1-9][0-9]*\.json)$' }
             else { '^manager/(?:metadata/[1-9][0-9]*\.(?:root|targets|snapshot)\.json|targets/[a-f0-9]{64}\.royal-sword-manager-windows-amd64\.exe)$' }
$pointerName = if ($Channel -eq 'Game') { 'game/latest.json' } else { 'manager/metadata/timestamp.json' }
$prefix = Join-Path $base $Channel.ToLowerInvariant()
$files = @(Get-ChildItem -LiteralPath $prefix -Recurse -File | ForEach-Object {
    if ($_.Attributes -band [IO.FileAttributes]::ReparsePoint) { throw "Linked publication file $($_.FullName)." }
    [PSCustomObject]@{ Name = $_.FullName.Substring($base.Length).TrimStart('\','/').Replace('\','/'); Path = $_.FullName }
})
$pointer = @($files | Where-Object Name -ceq $pointerName)
if ($pointer.Count -ne 1) { throw "Expected $pointerName." }
$payload = @($files | Where-Object Name -cne $pointerName)
foreach ($file in $payload) {
    if ($file.Name -cnotmatch $immutable) { throw "Unexpected publication file $($file.Name)." }
    if ($file.Name -match '/([a-f0-9]{64})(?:$|\.)') {
        if ((Get-FileHash -LiteralPath $file.Path -Algorithm SHA256).Hash -ne $Matches[1]) {
            throw "Publication hash differs from the object name for $($file.Name)."
        }
    }
}

function Copy-ReleaseObject($File, [string]$Cache) {
    $target = "s3://$Bucket/$($File.Name)"
    if ($PSCmdlet.ShouldProcess($target, 'Upload release artifact')) {
        $arguments = @('s3', 'cp', $File.Path, $target, '--only-show-errors', '--cache-control', $Cache)
        if ($EndpointUrl) { $arguments += @('--endpoint-url', $EndpointUrl.AbsoluteUri) }
        & aws @arguments
        if ($LASTEXITCODE -ne 0) { throw "Upload failed for $($File.Name)." }
    }
}
foreach ($file in ($payload | Sort-Object Name)) {
    Copy-ReleaseObject $file 'public,max-age=31536000,immutable'
}
Copy-ReleaseObject $pointer[0] 'no-cache,max-age=0,must-revalidate'
