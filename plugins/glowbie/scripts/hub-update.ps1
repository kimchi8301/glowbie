# Glowbie Hub 업데이트 스크립트 (Windows PowerShell)
# 원격 hub.json을 fetch하여 로컬 업데이트

$ErrorActionPreference = "Stop"

$ProjectRoot = if ($env:CLAUDE_PROJECT_DIR) { $env:CLAUDE_PROJECT_DIR } else { Get-Location }
$GlowbieDir = Join-Path $ProjectRoot ".claude\glowbie"
$HubFile = Join-Path $GlowbieDir "hub.json"
$ErrorsLog = Join-Path $GlowbieDir "logs\errors.jsonl"

# hub.json 존재 확인
if (-not (Test-Path $HubFile)) {
    Write-Host "[glowbie-hub] hub.json이 없습니다. /glowbie-init을 먼저 실행하세요."
    exit 1
}

# hub.json 읽기
try {
    $hub = Get-Content $HubFile -Raw | ConvertFrom-Json
} catch {
    Write-Host "[glowbie-hub] hub.json 파싱 실패: $_"
    exit 1
}

# remote URL 확인
if (-not $hub.remote -or $hub.remote -eq "") {
    Write-Host "[glowbie-hub] remote URL이 설정되지 않았습니다."
    Write-Host "[glowbie-hub] hub.json의 `"remote`" 필드를 설정하거나, 수동으로 관리하세요."
    exit 0
}

Write-Host "[glowbie-hub] 원격 허브 업데이트 중..."
Write-Host "[glowbie-hub] URL: $($hub.remote)"

$tempFile = [System.IO.Path]::GetTempFileName()

try {
    # 원격 다운로드
    Invoke-WebRequest -Uri $hub.remote -OutFile $tempFile -TimeoutSec 10 -UseBasicParsing

    # JSON 파싱
    $remoteHub = Get-Content $tempFile -Raw | ConvertFrom-Json

    $localV = if ($hub.v) { $hub.v } else { 0 }
    $remoteV = if ($remoteHub.v) { $remoteHub.v } else { 0 }

    if ($remoteV -ne $localV) {
        # 버전이 다르면 덮어쓰기
        Copy-Item $tempFile $HubFile -Force
        Write-Host "[glowbie-hub] hub.json 업데이트 완료 (v$localV → v$remoteV)"
    } else {
        # 버전이 같으면 updated만 갱신
        $hub.updated = (Get-Date -Format "yyyy-MM-dd")
        $hub | ConvertTo-Json -Depth 10 | Out-File $HubFile -Encoding utf8NoBOM
        Write-Host "[glowbie-hub] 이미 최신 버전입니다 (v$localV). updated 갱신됨."
    }

    # 소스 수 출력
    $sourceCount = $hub.hub.Count
    Write-Host "[glowbie-hub] 등록된 소스: ${sourceCount}개"

} catch {
    $errorMsg = $_.Exception.Message
    Write-Host "[glowbie-hub] 원격 fetch 실패: $errorMsg"
    Write-Host "[glowbie-hub] 기존 hub.json 유지됨."

    # 에러 로그 기록
    $logsDir = Split-Path $ErrorsLog -Parent
    if (-not (Test-Path $logsDir)) {
        New-Item -ItemType Directory -Path $logsDir -Force | Out-Null
    }

    $errorEntry = @{
        time = (Get-Date -Format "o")
        action = "hub-update"
        error = $errorMsg
    } | ConvertTo-Json -Compress

    Add-Content -Path $ErrorsLog -Value $errorEntry

} finally {
    if (Test-Path $tempFile) {
        Remove-Item $tempFile -Force
    }
}
