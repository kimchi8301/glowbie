#!/usr/bin/env bash
set -euo pipefail

# Glowbie 초기화 스크립트 (Linux/macOS)
# Usage: init.sh [-Force]

FORCE=false
[[ "${1:-}" == "-Force" ]] && FORCE=true

PROJECT_ROOT="${CLAUDE_PROJECT_DIR:-.}"
GLOWBIE_DIR="$PROJECT_ROOT/.claude/glowbie"
CLAUDE_MD="$PROJECT_ROOT/CLAUDE.md"
CLAUDE_GLOWBIE_MD="$GLOWBIE_DIR/CLAUDE-glowbie.md"

echo "[glowbie] 초기화 시작..."

# 1. 디렉토리 생성
mkdir -p "$GLOWBIE_DIR/logs"
mkdir -p "$PROJECT_ROOT/.claude/skills"
echo "[glowbie] 디렉토리 생성 완료"

# 2. registry.json (없거나 Force면 생성)
if [ ! -f "$GLOWBIE_DIR/registry.json" ] || [ "$FORCE" = true ]; then
  cat > "$GLOWBIE_DIR/registry.json" << 'EOF'
{
  "v": 1,
  "n": 0,
  "gc": 50,
  "items": {}
}
EOF
  echo "[glowbie] registry.json 생성 완료"
fi

# 3. hub.json (없거나 Force면 시드 생성)
if [ ! -f "$GLOWBIE_DIR/hub.json" ] || [ "$FORCE" = true ]; then
  cat > "$GLOWBIE_DIR/hub.json" << 'EOF'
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
EOF
  echo "[glowbie] hub.json 시드 생성 완료"
fi

# 4. CLAUDE-glowbie.md (없거나 Force면 생성)
if [ ! -f "$CLAUDE_GLOWBIE_MD" ] || [ "$FORCE" = true ]; then
  cat > "$CLAUDE_GLOWBIE_MD" << 'GLOWBIEMD'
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
GLOWBIEMD
  echo "[glowbie] CLAUDE-glowbie.md 생성 완료"
fi

# 5. CLAUDE.md 처리
REFERENCE_LINE=".claude/glowbie/CLAUDE-glowbie.md"

if [ -f "$CLAUDE_MD" ]; then
  # --- 기존 CLAUDE.md 있음: glowbie 참조만 추가 ---
  if ! grep -q "$REFERENCE_LINE" "$CLAUDE_MD" 2>/dev/null; then
    printf '\n## Self-Evolving Skill System\n%s 파일의 지침을 따르세요.\n' \
      "$REFERENCE_LINE" >> "$CLAUDE_MD"
    echo "[glowbie] CLAUDE.md에 참조 추가 완료"
  else
    echo "[glowbie] CLAUDE.md에 이미 참조가 있습니다"
  fi
else
  # --- CLAUDE.md 없음: 프로젝트 탐색 → 자동 생성 (v8) ---
  echo "[glowbie] CLAUDE.md 미존재. 프로젝트 탐색 시작..."

  SCAN_SCRIPT="$(dirname "$0")/scan-project.sh"
  if [ -f "$SCAN_SCRIPT" ]; then
    bash "$SCAN_SCRIPT"
  else
    echo "[glowbie] scan-project.sh 없음. 기본 골격 생성..."
  fi

  # project-context.json이 있으면 에이전트가 CLAUDE.md 작성
  if [ -f "$GLOWBIE_DIR/project-context.json" ]; then
    echo "[glowbie] project-context.json 생성됨. 에이전트가 CLAUDE.md를 작성합니다."
    echo "__NEEDS_CLAUDE_MD_GENERATION__"
  else
    # 폴백: 최소 골격
    PROJECT_NAME=$(basename "$PROJECT_ROOT")
    cat > "$CLAUDE_MD" << EOF
# $PROJECT_NAME

TODO: 프로젝트 설명 추가

## Self-Evolving Skill System
$REFERENCE_LINE 파일의 지침을 따르세요.
EOF
    echo "[glowbie] CLAUDE.md 기본 골격 생성 완료"
  fi
fi

# 6. 기존 스킬/에이전트 스캔
SKILLS_DIR="$PROJECT_ROOT/.claude/skills"
scan_count=0

if [ -d "$SKILLS_DIR" ]; then
  for skill_dir in "$SKILLS_DIR"/*/; do
    [ -d "$skill_dir" ] || continue
    skill_name=$(basename "$skill_dir")
    if [ -f "$skill_dir/SKILL.md" ]; then
      # glowbie 태그가 없는 기존 스킬만 등록
      if ! grep -q "glowbie:" "$skill_dir/SKILL.md" 2>/dev/null; then
        # jq가 있으면 registry에 추가
        if command -v jq &>/dev/null; then
          exists=$(jq -r --arg k "$skill_name" '.items[$k] // empty' "$GLOWBIE_DIR/registry.json" 2>/dev/null)
          if [ -z "$exists" ]; then
            jq --arg k "$skill_name" '.items[$k] = ["s","u",0,0,3.0,1,false]' \
              "$GLOWBIE_DIR/registry.json" > "$GLOWBIE_DIR/registry.tmp" \
              && mv "$GLOWBIE_DIR/registry.tmp" "$GLOWBIE_DIR/registry.json"
            scan_count=$((scan_count + 1))
          fi
        fi
      fi
    fi
  done
fi

echo "[glowbie] 초기화 완료. 기존 스킬 ${scan_count}개 등록."
