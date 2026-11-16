param(
    [switch]$DryRun
)

$ErrorActionPreference = "Stop"
$env:PYTHONUTF8 = "1"
$env:PYTHONIOENCODING = "utf-8"
[Console]::OutputEncoding = New-Object System.Text.UTF8Encoding($false)
$projectRoot = $PSScriptRoot
$pythonPath = Join-Path $projectRoot ".venv\Scripts\python.exe"
$logDir = Join-Path $projectRoot "logs"
$timestamp = Get-Date -Format "yyyy-MM-dd_HH-mm-ss"
$logPath = Join-Path $logDir "$timestamp.log"

if (-not (Test-Path -LiteralPath $pythonPath)) {
    throw "项目依赖尚未安装，请先运行 .\setup.ps1"
}

New-Item -ItemType Directory -Path $logDir -Force | Out-Null

$envFile = Join-Path $projectRoot ".env"
if (Test-Path -LiteralPath $envFile) {
    foreach ($line in Get-Content -LiteralPath $envFile -Encoding utf8) {
        $trimmed = $line.Trim()
        if (-not $trimmed -or $trimmed.StartsWith("#") -or -not $trimmed.Contains("=")) {
            continue
        }
        $parts = $trimmed.Split("=", 2)
        $name = $parts[0].Trim()
        $value = $parts[1].Trim().Trim('"').Trim("'")
        if ($name -and $value) {
            [Environment]::SetEnvironmentVariable($name, $value, "Process")
        }
    }
}

$arguments = @((Join-Path $projectRoot "fetch_news.py"))
if ($DryRun) {
    $arguments += "--dry-run"
}

$startedAt = Get-Date -Format "yyyy-MM-dd HH:mm:ss"
$output = & $pythonPath @arguments 2>&1
$exitCode = $LASTEXITCODE

$logLines = @("[$startedAt] 开始运行", $output, "[$(Get-Date -Format 'yyyy-MM-dd HH:mm:ss')] 退出码: $exitCode")
$logLines | ForEach-Object { Add-Content -LiteralPath $logPath -Value $_ -Encoding utf8 }
$output | ForEach-Object { Write-Host $_ }

exit $exitCode
