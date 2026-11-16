param(
    [string]$PortablePython = "python"
)

$ErrorActionPreference = "Stop"
$projectRoot = $PSScriptRoot
$venvPath = Join-Path $projectRoot ".venv"
$pythonPath = Join-Path $venvPath "Scripts\python.exe"
$taskName = "AI股神-每日科技资讯"
$runnerPath = Join-Path $projectRoot "run_daily.ps1"
$envPath = Join-Path $projectRoot ".env"
$envExamplePath = Join-Path $projectRoot ".env.example"

if (-not (Test-Path -LiteralPath $pythonPath)) {
    Write-Host "正在创建 Python 虚拟环境..."
    & $PortablePython -m venv $venvPath
    if ($LASTEXITCODE -ne 0) {
        throw "Python 虚拟环境创建失败，请确认 python 命令可用。"
    }
}

Write-Host "正在安装 Python 依赖..."
& $pythonPath -m pip install --upgrade pip
& $pythonPath -m pip install -r (Join-Path $projectRoot "requirements.txt")
if ($LASTEXITCODE -ne 0) {
    throw "Python 依赖安装失败。"
}

if (-not (Test-Path -LiteralPath $envPath)) {
    Copy-Item -LiteralPath $envExamplePath -Destination $envPath
    Write-Host "已创建配置文件：$envPath"
}

$action = New-ScheduledTaskAction `
    -Execute "powershell.exe" `
    -Argument "-NoProfile -ExecutionPolicy Bypass -File `"$runnerPath`"" `
    -WorkingDirectory $projectRoot
$trigger = New-ScheduledTaskTrigger -Daily -At "09:00"
$settings = New-ScheduledTaskSettingsSet `
    -StartWhenAvailable `
    -ExecutionTimeLimit (New-TimeSpan -Minutes 30) `
    -AllowStartIfOnBatteries `
    -DontStopIfGoingOnBatteries

Register-ScheduledTask `
    -TaskName $taskName `
    -Action $action `
    -Trigger $trigger `
    -Settings $settings `
    -Description "每天北京时间 09:00 抓取科技资讯并推送到微信" `
    -Force | Out-Null

Write-Host "每日 09:00 计划任务已创建：$taskName"
Write-Host "配置文件：$envPath"
Write-Host "请填写 SEND_KEY 后运行 .\run_daily.ps1 做一次真实推送测试。"
