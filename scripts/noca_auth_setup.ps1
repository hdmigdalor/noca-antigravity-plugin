<#
.SYNOPSIS
    One-time local OAuth 2.0 (PKCE + DCR) setup helper for the Noca Remote Agent skill.
.DESCRIPTION
    Works on built-in Windows PowerShell 5.1 and PowerShell 7+ with zero dependencies.
    Opens your browser to sign in to Noca, exchanges the authorization code for a
    refresh_token, verifies access to https://app.noca.ai/mcp, copies the resulting
    `noca1:...` bundle to your clipboard, and prints it so you can save it as
    NOCA_MCP_AUTH in Antigravity.
.EXAMPLE
    .\noca_auth_setup.ps1
#>

[CmdletBinding()]
param(
    [string]$McpUrl = "https://app.noca.ai/mcp",
    [int]$Port = 0
)

$ErrorActionPreference = "Stop"

# Ensure TLS 1.2 on Windows PowerShell 5.1
try {
    [Net.ServicePointManager]::SecurityProtocol = [Net.ServicePointManager]::SecurityProtocol -bor [Net.SecurityProtocolType]::Tls12
} catch {
    # Ignore on newer .NET runtimes where TLS is OS-managed
}

function ConvertTo-Base64Url {
    param([byte[]]$Bytes)
    $b64 = [Convert]::ToBase64String($Bytes)
    return $b64.TrimEnd('=').Replace('+', '-').Replace('/', '_')
}

function New-RandomBase64Url {
    param([int]$NumBytes)
    $bytes = New-Object byte[] $NumBytes
    $rng = [System.Security.Cryptography.RandomNumberGenerator]::Create()
    try {
        $rng.GetBytes($bytes)
    } finally {
        $rng.Dispose()
    }
    return ConvertTo-Base64Url -Bytes $bytes
}

function Get-Sha256Base64Url {
    param([string]$Text)
    $sha = [System.Security.Cryptography.SHA256]::Create()
    try {
        $hash = $sha.ComputeHash([System.Text.Encoding]::ASCII.GetBytes($Text))
    } finally {
        $sha.Dispose()
    }
    return ConvertTo-Base64Url -Bytes $hash
}

function ConvertTo-QueryString {
    param([System.Collections.IDictionary]$Params)
    $pairs = @()
    foreach ($key in $Params.Keys) {
        $k = [System.Uri]::EscapeDataString([string]$key)
        $v = [System.Uri]::EscapeDataString([string]$Params[$key])
        $pairs += "$k=$v"
    }
    return ($pairs -join "&")
}

function ConvertFrom-QueryString {
    param([string]$Query)
    $map = @{}
    if ([string]::IsNullOrEmpty($Query)) { return $map }
    $clean = $Query.TrimStart('?')
    foreach ($part in ($clean -split '&')) {
        if ([string]::IsNullOrEmpty($part)) { continue }
        $kv = $part -split '=', 2
        $k = [System.Uri]::UnescapeDataString($kv[0].Replace('+', ' '))
        $v = if ($kv.Length -gt 1) { [System.Uri]::UnescapeDataString($kv[1].Replace('+', ' ')) } else { "" }
        $map[$k] = $v
    }
    return $map
}

function Get-FreePort {
    param([int]$PreferredPort)
    if ($PreferredPort -gt 0) { return $PreferredPort }
    $tcp = New-Object System.Net.Sockets.TcpListener([System.Net.IPAddress]::Loopback, 0)
    $tcp.Start()
    try {
        return $tcp.LocalEndpoint.Port
    } finally {
        $tcp.Stop()
    }
}

# 1. Discover OAuth metadata (RFC 9728 + RFC 8414)
Write-Host "Discovering OAuth metadata for $McpUrl..." -ForegroundColor Cyan
$mcpUri = [System.Uri]$McpUrl
$origin = "$($mcpUri.Scheme)://$($mcpUri.Authority)"
$path = $mcpUri.AbsolutePath.TrimEnd('/')

$prmUrl = "$origin/.well-known/oauth-protected-resource$path"
$prm = Invoke-RestMethod -Uri $prmUrl -Method Get -Headers @{ Accept = "application/json" }
$authServer = if ($prm.authorization_servers -and $prm.authorization_servers.Count -gt 0) {
    [string]$prm.authorization_servers[0]
} else {
    $McpUrl
}

$asUri = [System.Uri]$authServer
$asOrigin = "$($asUri.Scheme)://$($asUri.Authority)"
$asPath = $asUri.AbsolutePath.TrimEnd('/')
$metaUrl = "$asOrigin/.well-known/oauth-authorization-server$asPath"
$meta = Invoke-RestMethod -Uri $metaUrl -Method Get -Headers @{ Accept = "application/json" }

$authEp = [string]$meta.authorization_endpoint
$tokenEp = [string]$meta.token_endpoint
$regEp = [string]$meta.registration_endpoint
if ([string]::IsNullOrEmpty($regEp)) {
    throw "Noca OAuth server did not advertise a registration_endpoint."
}

# 2. Pick a local port and register a dynamic PKCE OAuth client (RFC 7591)
$listenPort = Get-FreePort -PreferredPort $Port
$redirectUri = "http://localhost:$listenPort/callback"
$listenerPrefix = "http://localhost:$listenPort/"

Write-Host "Registering temporary OAuth PKCE client ($redirectUri)..." -ForegroundColor Cyan
$regBody = ([ordered]@{
    client_name                = "Antigravity Remote Noca Skill"
    redirect_uris              = @($redirectUri)
    grant_types                = @("authorization_code", "refresh_token")
    response_types             = @("code")
    token_endpoint_auth_method = "none"
}) | ConvertTo-Json -Compress

$client = Invoke-RestMethod -Uri $regEp -Method Post -ContentType "application/json" -Body $regBody -Headers @{ Accept = "application/json" }
$clientId = [string]$client.client_id
$clientSecret = if ($client.PSObject.Properties.Name -contains "client_secret" -and $client.client_secret) {
    [string]$client.client_secret
} else {
    ""
}

# 3. Generate PKCE S256 challenge & state
$codeVerifier = New-RandomBase64Url -NumBytes 48
$codeChallenge = Get-Sha256Base64Url -Text $codeVerifier
$state = New-RandomBase64Url -NumBytes 24

$authQuery = ConvertTo-QueryString -Params ([ordered]@{
    response_type         = "code"
    client_id             = $clientId
    redirect_uri          = $redirectUri
    code_challenge        = $codeChallenge
    code_challenge_method = "S256"
    state                 = $state
})
$authorizeUrl = "$authEp`?$authQuery"

# 4. Start local loopback listener and open browser
$listener = New-Object System.Net.HttpListener
$listener.Prefixes.Add($listenerPrefix)
$listener.Start()

$authResult = $null
try {
    Write-Host ""
    Write-Host "Opening browser to sign in to Noca..." -ForegroundColor Green
    Write-Host "If your browser does not open automatically, open this URL:" -ForegroundColor Yellow
    Write-Host $authorizeUrl
    Write-Host ""

    try {
        Start-Process $authorizeUrl | Out-Null
    } catch {
        # User can still copy the printed URL manually
    }

    while ($null -eq $authResult) {
        $context = $listener.GetContext()
        $req = $context.Request
        $res = $context.Response

        if ($req.Url.AbsolutePath.TrimEnd('/') -ne "/callback") {
            $res.StatusCode = 404
            $res.Close()
            continue
        }

        $qs = ConvertFrom-QueryString -Query $req.Url.Query
        $authResult = $qs

        $html = if ($qs["code"]) {
            "<!doctype html><html><body style='font-family:sans-serif;padding:2rem'><h2>Noca authorization complete</h2><p>You can close this tab and return to PowerShell.</p></body></html>"
        } else {
            "<!doctype html><html><body style='font-family:sans-serif;padding:2rem'><h2>Noca authorization failed</h2><p>$($qs['error']): $($qs['error_description'])</p></body></html>"
        }
        $buf = [System.Text.Encoding]::UTF8.GetBytes($html)
        $res.StatusCode = 200
        $res.ContentType = "text/html; charset=utf-8"
        $res.ContentLength64 = $buf.Length
        $res.OutputStream.Write($buf, 0, $buf.Length)
        $res.Close()
    }
} finally {
    $listener.Stop()
    $listener.Close()
}

if ($authResult["error"]) {
    throw "OAuth error: $($authResult['error']) ($($authResult['error_description']))"
}
if ($authResult["state"] -ne $state) {
    throw "OAuth state mismatch; aborting."
}
if (-not $authResult["code"]) {
    throw "No authorization code received."
}

# 5. Exchange code for tokens
Write-Host "Exchanging authorization code for tokens..." -ForegroundColor Cyan
$tokenParams = [ordered]@{
    grant_type    = "authorization_code"
    code          = $authResult["code"]
    redirect_uri  = $redirectUri
    client_id     = $clientId
    code_verifier = $codeVerifier
}
if ($clientSecret) {
    $tokenParams["client_secret"] = $clientSecret
}
$tokenBody = ConvertTo-QueryString -Params $tokenParams

$tokens = Invoke-RestMethod -Uri $tokenEp -Method Post -ContentType "application/x-www-form-urlencoded" -Body $tokenBody -Headers @{ Accept = "application/json" }
$accessToken = [string]$tokens.access_token
$refreshToken = if ($tokens.PSObject.Properties.Name -contains "refresh_token" -and $tokens.refresh_token) {
    [string]$tokens.refresh_token
} else {
    ""
}
if ([string]::IsNullOrEmpty($accessToken)) {
    throw "Token response did not include an access_token."
}

# 6. Smoke-test MCP initialize call
$initBody = ([ordered]@{
    jsonrpc = "2.0"
    id      = 1
    method  = "initialize"
    params  = [ordered]@{
        protocolVersion = "2025-03-26"
        capabilities    = @{}
        clientInfo      = [ordered]@{
            name    = "noca-auth-setup-ps1"
            version = "1.0.0"
        }
    }
}) | ConvertTo-Json -Depth 5 -Compress

Invoke-WebRequest -Uri $McpUrl -Method Post -UseBasicParsing `
    -ContentType "application/json" `
    -Headers @{
        Accept        = "application/json, text/event-stream"
        Authorization = "Bearer $accessToken"
    } `
    -Body $initBody | Out-Null

Write-Host "Verified live connection to Noca MCP!" -ForegroundColor Green
Write-Host ""

if ([string]::IsNullOrEmpty($refreshToken)) {
    Write-Warning "Noca did not return a refresh_token. Save the access token as NOCA_MCP_TOKEN instead."
    exit 1
}

# 7. Encode noca1:<base64url> bundle
$bundle = [ordered]@{
    client_id      = $clientId
    refresh_token  = $refreshToken
    token_endpoint = $tokenEp
    mcp_url        = $McpUrl
}
if ($clientSecret) {
    $bundle["client_secret"] = $clientSecret
}

$bundleJson = $bundle | ConvertTo-Json -Compress
$encoded = "noca1:" + (ConvertTo-Base64Url -Bytes ([System.Text.Encoding]::UTF8.GetBytes($bundleJson)))

$copied = $false
try {
    Set-Clipboard -Value $encoded
    $copied = $true
} catch {
    $copied = $false
}

Write-Host ("=" * 72) -ForegroundColor Cyan
Write-Host "Save the line below as the NOCA_MCP_AUTH secret in Antigravity" -ForegroundColor Cyan
Write-Host "(paste it into the Noca MCP OAuth Auth Bundle credential card):" -ForegroundColor Cyan
Write-Host ("=" * 72) -ForegroundColor Cyan
Write-Host $encoded
Write-Host ("=" * 72) -ForegroundColor Cyan
if ($copied) {
    Write-Host "(Copied to clipboard automatically!)" -ForegroundColor Green
}
