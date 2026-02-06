# Glowbie GC (Garbage Collection) 분석 스크립트 (Windows PowerShell)
# 삭제 후보를 분석하여 gc-result.json 생성
# 실제 삭제는 수행하지 않음 (에이전트가 user confirm 후 실행)

$ErrorActionPreference = "Stop"

$ProjectRoot = if ($env:CLAUDE_PROJECT_DIR) { $env:CLAUDE_PROJECT_DIR } else { Get-Location }
$GlowbieDir = Join-Path $ProjectRoot ".claude\glowbie"
$RegistryFile = Join-Path $GlowbieDir "registry.json"
$GcResultFile = Join-Path $GlowbieDir "gc-result.json"

# registry.json 존재 확인
if (-not (Test-Path $RegistryFile)) {
    Write-Host "[glowbie-gc] registry.json이 없습니다. /glowbie-init을 먼저 실행하세요."
    exit 1
}

Write-Host "[glowbie-gc] GC 분석 시작..."

# registry 읽기
try {
    $registry = Get-Content $RegistryFile -Raw | ConvertFrom-Json
} catch {
    Write-Host "[glowbie-gc] registry.json 파싱 실패: $_"
    exit 1
}

$n = if ($registry.n) { $registry.n } else { 0 }
$gcThreshold = if ($registry.gc) { $registry.gc } else { 50 }

Write-Host "[glowbie-gc] 현재 호출 횟수: ${n}회"
Write-Host "[glowbie-gc] GC 임계값: ${gcThreshold}회"

# 삭제 기준:
# - uses (index 2) < 3
# - (n - last (index 3)) > 50
# - score (index 4) < 2.5
# - pinned (index 6) != true

$deleteCandidates = @()
$allSkills = @()

# items 순회
if ($registry.items) {
    $registry.items.PSObject.Properties | ForEach-Object {
        $name = $_.Name
        $value = $_.Value

        # 배열 형식: [type, origin, uses, last, score, ver, pinned]
        $uses = $value[2]
        $last = $value[3]
        $score = $value[4]
        $pinned = $value[6]

        $gap = $n - $last

        # 삭제 조건 검사
        if ($uses -lt 3 -and $gap -gt 50 -and $score -lt 2.5 -and $pinned -ne $true) {
            $deleteCandidates += @{
                name = $name
                uses = $uses
                gap = $gap
                score = $score
            }
        }

        # 전체 스킬 목록 (Top 3용)
        $allSkills += @{
            name = $name
            uses = $uses
        }
    }
}

# Top 3 추출 (uses 기준 정렬)
$top3 = $allSkills | Sort-Object -Property uses -Descending | Select-Object -First 3 | ForEach-Object { $_.name }

$candidateCount = $deleteCandidates.Count

Write-Host "[glowbie-gc] 삭제 후보: ${candidateCount}개"

# gc-result.json 생성
$gcResult = @{
    analyzed_at = $n
    top3 = @($top3)
    delete_candidates = @($deleteCandidates)
}

$gcResult | ConvertTo-Json -Depth 10 | Out-File $GcResultFile -Encoding utf8NoBOM

Write-Host "[glowbie-gc] gc-result.json 생성 완료"

# 결과 요약
if ($candidateCount -gt 0) {
    Write-Host ""
    Write-Host "[glowbie-gc] 삭제 후보 목록:"
    $deleteCandidates | ForEach-Object {
        Write-Host "  - $($_.name): ★$($_.score) #$($_.uses) ($($_.gap)회 미사용)"
    }
    Write-Host ""
    Write-Host "[glowbie-gc] ⚠️ 실제 삭제는 /glowbie-status에서 확인 후 진행하세요."
} else {
    Write-Host "[glowbie-gc] 삭제 후보가 없습니다. 모든 스킬이 활발히 사용 중입니다."
}

# Top 3 출력
Write-Host ""
Write-Host "[glowbie-gc] Top 3 스킬:"
$top3 | ForEach-Object {
    Write-Host "  🏆 $_"
}
