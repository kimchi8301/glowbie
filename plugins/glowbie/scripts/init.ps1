# Glowbie 초기화 스크립트 (Windows PowerShell)
# Usage: init.ps1 [-Force]

param(
    [switch]$Force
)

$ErrorActionPreference = "Stop"

$ProjectRoot = if ($env:CLAUDE_PROJECT_DIR) { $env:CLAUDE_PROJECT_DIR } else { Get-Location }
$GlowbieDir = Join-Path $ProjectRoot ".claude\glowbie"
$LogsDir = Join-Path $GlowbieDir "logs"
$SkillsDir = Join-Path $ProjectRoot ".claude\skills"
$ClaudeMd = Join-Path $ProjectRoot "CLAUDE.md"
$GlowbieMd = Join-Path $GlowbieDir "CLAUDE-glowbie.md"

Write-Host "[glowbie] 초기화 시작..."

# 1. 디렉토리 생성
New-Item -ItemType Directory -Path $LogsDir -Force | Out-Null
New-Item -ItemType Directory -Path $SkillsDir -Force | Out-Null
Write-Host "[glowbie] 디렉토리 생성 완료"

# 2. registry.json
$RegistryPath = Join-Path $GlowbieDir "registry.json"
if (-not (Test-Path $RegistryPath) -or $Force) {
    @'
{
  "v": 1,
  "n": 0,
  "gc": 50,
  "items": {}
}
'@ | Out-File -FilePath $RegistryPath -Encoding utf8NoBOM
    Write-Host "[glowbie] registry.json 생성 완료"
}

# 3. hub.json
$HubPath = Join-Path $GlowbieDir "hub.json"
if (-not (Test-Path $HubPath) -or $Force) {
    @'
{
  "v": 1,
  "updated": "2026-02-05",
  "description": "Glowbie Reference Hub",
  "remote": "https://raw.githubusercontent.com/kimchi8301/glowbie/main/hub.json",
  "categories": {
    "general": "General purpose skills",
    "frontend": "React, Next.js, Vue, Svelte",
    "backend": "API, server development",
    "db": "Database (PostgreSQL, Supabase, Prisma)",
    "infra": "Infrastructure/DevOps",
    "security": "Security research, vulnerability detection",
    "ml": "Machine Learning/AI workflows",
    "mobile": "React Native, Expo, Flutter",
    "monitoring": "Sentry, logging, error tracking"
  },
  "hub": [
    ["general", "anthropics/skills", "Anthropic official"],
    ["frontend", "vercel-labs/agent-skills", "React/Next.js best practices"],
    ["infra", "cloudflare/skills", "Workers, Agents SDK"],
    ["monitoring", "getsentry/skills", "Sentry team skills"],
    ["security", "trailofbits/skills", "Security audit workflows"],
    ["db", "supabase/agent-skills", "PostgreSQL, Supabase"],
    ["mobile", "expo/skills", "React Native, Expo"],
    ["ml", "huggingface/skills", "ML/AI workflows"]
  ],
  "catalogs": [
    ["VoltAgent/awesome-agent-skills", "200+ skills collection"],
    ["VoltAgent/awesome-claude-code-subagents", "100+ subagents"],
    ["travisvn/awesome-claude-skills", "Curated skills"]
  ],
  "tools": [
    ["vercel-labs/skills", "npx skills CLI"]
  ]
}
'@ | Out-File -FilePath $HubPath -Encoding utf8NoBOM
    Write-Host "[glowbie] hub.json 시드 생성 완료"
}

# 4. CLAUDE-glowbie.md
if (-not (Test-Path $GlowbieMd) -or $Force) {
    @'
# CLAUDE-glowbie.md
# ⚠️ 자동 관리 파일. 직접 수정 금지.

## 지침
1. 매 프롬프트: `.claude/glowbie/registry.json`으로 스킬 매칭
2. 스킬 사용 시: registry uses++ 갱신
3. 작업 완료 시: 사용된 스킬 푸터 1줄 표시

## 백그라운드 위임 (glowbie-worker)
- 스킬 생성/패치: Task(glowbie-worker) 백그라운드
- GC 분석 (50회마다): Task(glowbie-worker) 백그라운드
- hub 업데이트 (3일마다): Task(glowbie-worker) 백그라운드
- GC 삭제: user confirm 후 메인에서 실행

## 삭제 기준
uses < 3 AND gap > 50 AND score < 2.5 AND !pinned

## 푸터 형식
```
─────
📌 skill-name(v1·hub) ★4.2 #48 · other-skill(v2·auto) ★4.0 #32
```
형식: `이름(버전·origin) ★점수 #사용횟수`
- hub = 허브 참조 생성, auto = 자체 생성, origin 없으면 user 기존

## GC 주기 도달 시 추가 표시 (n % gc == 0)
```
📊 스킬 현황 ({n}회차)
  🏆 top1 #n · top2 #n · top3 #n
  🗑️ old-skill ★1.8 #1 ({gap}회 미사용) — 삭제? [Y/N]
```
'@ | Out-File -FilePath $GlowbieMd -Encoding utf8NoBOM
    Write-Host "[glowbie] CLAUDE-glowbie.md 생성 완료"
}

# 5. CLAUDE.md 참조 라인
$ReferenceLine = ".claude/glowbie/CLAUDE-glowbie.md"

if (Test-Path $ClaudeMd) {
    $content = Get-Content $ClaudeMd -Raw -ErrorAction SilentlyContinue
    if ($content -and $content -notmatch [regex]::Escape($ReferenceLine)) {
        Add-Content -Path $ClaudeMd -Value "`n## Self-Evolving Skill System`n$ReferenceLine 파일의 지침을 따르세요."
        Write-Host "[glowbie] CLAUDE.md에 참조 추가 완료"
    } else {
        Write-Host "[glowbie] CLAUDE.md에 이미 참조가 있습니다"
    }
} else {
    # CLAUDE.md 없음 → 프로젝트 탐색 (v8)
    Write-Host "[glowbie] CLAUDE.md 미존재. 프로젝트 탐색 시작..."

    $ScanScript = Join-Path (Split-Path $MyInvocation.MyCommand.Path) "scan-project.ps1"
    if (Test-Path $ScanScript) {
        & $ScanScript
    } else {
        Write-Host "[glowbie] scan-project.ps1 없음. 기본 골격 생성..."
    }

    $ContextFile = Join-Path $GlowbieDir "project-context.json"
    if (Test-Path $ContextFile) {
        Write-Host "[glowbie] project-context.json 생성됨. 에이전트가 CLAUDE.md를 작성합니다."
        Write-Host "__NEEDS_CLAUDE_MD_GENERATION__"
    } else {
        # 폴백: 최소 골격
        $ProjectName = Split-Path $ProjectRoot -Leaf
        @"
# $ProjectName

TODO: 프로젝트 설명 추가

## Self-Evolving Skill System
$ReferenceLine 파일의 지침을 따르세요.
"@ | Out-File -FilePath $ClaudeMd -Encoding utf8NoBOM
        Write-Host "[glowbie] CLAUDE.md 기본 골격 생성 완료"
    }
}

# 6. 기존 스킬 스캔
$scanCount = 0
if (Test-Path $SkillsDir) {
    Get-ChildItem -Path $SkillsDir -Directory -ErrorAction SilentlyContinue | ForEach-Object {
        $skillMd = Join-Path $_.FullName "SKILL.md"
        if ((Test-Path $skillMd) -and -not (Select-String -Path $skillMd -Pattern "glowbie:" -Quiet -ErrorAction SilentlyContinue)) {
            # registry에 등록 (PowerShell에서 JSON 조작)
            try {
                $registry = Get-Content $RegistryPath -Raw | ConvertFrom-Json
                $skillName = $_.Name
                if (-not $registry.items.PSObject.Properties[$skillName]) {
                    $registry.items | Add-Member -NotePropertyName $skillName -NotePropertyValue @("s", "u", 0, 0, 3.0, 1, $false)
                    $registry | ConvertTo-Json -Depth 10 | Out-File $RegistryPath -Encoding utf8NoBOM
                    $scanCount++
                }
            } catch {
                # JSON 파싱 실패 시 무시
            }
        }
    }
}

Write-Host "[glowbie] 초기화 완료. 기존 스킬 ${scanCount}개 등록."
