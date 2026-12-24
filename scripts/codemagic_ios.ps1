param(
    [ValidateSet("trigger", "status", "logs", "list")]
    [string]$Action = "status",
    [string]$Workflow = "ios-dry-run",
    [string]$Branch = "main",
    [string]$BuildId = ""
)

$ErrorActionPreference = "Stop"
$ProjectRoot = Split-Path -Parent $PSScriptRoot
$EnvFile = Join-Path $ProjectRoot ".env"

if (-not (Test-Path $EnvFile)) {
    Write-Error "Missing .env file at $EnvFile"
    exit 1
}

function Get-EnvValue([string]$Key) {
    $line = Get-Content $EnvFile | Where-Object { $_ -match "^$Key=" } | Select-Object -First 1
    if (-not $line) { return $null }
    return ($line -replace "^$Key=", "").Trim()
}

$Token = Get-EnvValue "CODEMAGIC_API_TOKEN"
$AppId = Get-EnvValue "CODEMAGIC_APP_ID"

if (-not $Token -or -not $AppId) {
    Write-Error "CODEMAGIC_API_TOKEN and CODEMAGIC_APP_ID must be set in .env"
    exit 1
}

$Headers = @{
    "x-auth-token" = $Token
    "Content-Type" = "application/json"
}

switch ($Action) {
    "trigger" {
        $body = @{
            appId      = $AppId
            workflowId = $Workflow
            branch     = $Branch
        } | ConvertTo-Json
        $resp = Invoke-RestMethod -Uri "https://api.codemagic.io/builds" -Headers $Headers -Method Post -Body $body
        Write-Output "TRIGGERED_BUILD_ID=$($resp.buildId)"
    }
    "list" {
        $resp = Invoke-RestMethod -Uri "https://api.codemagic.io/builds?appId=$AppId" -Headers $Headers -Method Get
        foreach ($b in ($resp.builds | Select-Object -First 5)) {
            Write-Output "BUILD: id=$($b._id) | workflow=$($b.workflowId) | status=$($b.status) | branch=$($b.branch) | started=$($b.startedAt)"
        }
    }
    "status" {
        if (-not $BuildId) {
            $list = Invoke-RestMethod -Uri "https://api.codemagic.io/builds?appId=$AppId" -Headers $Headers -Method Get
            $BuildId = $list.builds[0]._id
        }
        $resp = Invoke-RestMethod -Uri "https://api.codemagic.io/builds/$BuildId" -Headers $Headers -Method Get
        $b = $resp.build
        Write-Output "BUILD_ID=$($b._id)"
        Write-Output "WORKFLOW=$($b.workflowId)"
        Write-Output "STATUS=$($b.status)"
        Write-Output "MESSAGE=$($b.message)"
        foreach ($step in $b.buildActions) {
            Write-Output "  STEP: [$($step.status)] $($step.name)"
        }
    }
    "logs" {
        if (-not $BuildId) {
            $list = Invoke-RestMethod -Uri "https://api.codemagic.io/builds?appId=$AppId" -Headers $Headers -Method Get
            $BuildId = $list.builds[0]._id
        }
        $resp = Invoke-RestMethod -Uri "https://api.codemagic.io/builds/$BuildId" -Headers $Headers -Method Get
        $b = $resp.build
        Write-Output "BUILD_ID=$($b._id) | STATUS=$($b.status)"
        foreach ($step in $b.buildActions) {
            if ($step.status -eq "failed" -or $step.status -eq "warning") {
                Write-Output "=== LOGS FOR [$($step.status)] $($step.name) ==="
                $urls = @()
                if ($step.logUrl) { $urls += $step.logUrl }
                if ($step.subactions) {
                    foreach ($sub in $step.subactions) {
                        if ($sub.logUrl) { $urls += $sub.logUrl }
                    }
                }
                foreach ($u in $urls) {
                    $logText = Invoke-RestMethod -Uri $u -Headers $Headers -Method Get
                    $lines = ($logText | Out-String) -split "`n"
                    $tail = $lines | Select-Object -Last 120
                    $tail -join "`n"
                }
            }
        }
    }
}
