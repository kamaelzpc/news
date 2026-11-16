$ErrorActionPreference = "Stop"
$projectRoot = $PSScriptRoot
$secureKey = Read-Host "请输入 Server酱 SendKey（输入内容不会显示）" -AsSecureString
$bstr = [Runtime.InteropServices.Marshal]::SecureStringToBSTR($secureKey)

try {
    $plainKey = [Runtime.InteropServices.Marshal]::PtrToStringBSTR($bstr)
    if ([string]::IsNullOrWhiteSpace($plainKey) -or $plainKey.Length -lt 8) {
        throw "SendKey 格式无效。"
    }

    [Environment]::SetEnvironmentVariable("SEND_KEY", $plainKey, "User")
    $env:SEND_KEY = $plainKey
    Write-Host "SendKey 已保存到当前 Windows 用户环境变量。"
    Write-Host "现在执行一次真实抓取和微信推送测试..."
    & (Join-Path $projectRoot "run_daily.ps1")
    if ($LASTEXITCODE -ne 0) {
        throw "测试推送失败，请查看 logs 目录中的最新日志。"
    }
}
finally {
    if ($bstr -ne [IntPtr]::Zero) {
        [Runtime.InteropServices.Marshal]::ZeroFreeBSTR($bstr)
    }
    $plainKey = $null
    $secureKey = $null
}
