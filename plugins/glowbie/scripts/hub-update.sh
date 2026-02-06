#!/usr/bin/env bash
set -euo pipefail

# Glowbie Hub 업데이트 스크립트 (Linux/macOS)
# 원격 hub.json을 fetch하여 로컬 업데이트

PROJECT_ROOT="${CLAUDE_PROJECT_DIR:-.}"
GLOWBIE_DIR="$PROJECT_ROOT/.claude/glowbie"
HUB_FILE="$GLOWBIE_DIR/hub.json"
ERRORS_LOG="$GLOWBIE_DIR/logs/errors.jsonl"

# hub.json 존재 확인
if [ ! -f "$HUB_FILE" ]; then
  echo "[glowbie-hub] hub.json이 없습니다. /glowbie-init을 먼저 실행하세요."
  exit 1
fi

# jq 필요
if ! command -v jq &>/dev/null; then
  echo "[glowbie-hub] jq가 필요합니다. 설치 후 다시 시도하세요."
  exit 1
fi

# remote URL 확인
REMOTE=$(jq -r '.remote // empty' "$HUB_FILE" 2>/dev/null)
if [ -z "$REMOTE" ]; then
  echo "[glowbie-hub] remote URL이 설정되지 않았습니다."
  echo "[glowbie-hub] hub.json의 \"remote\" 필드를 설정하거나, 수동으로 관리하세요."
  exit 0
fi

echo "[glowbie-hub] 원격 허브 업데이트 중..."
echo "[glowbie-hub] URL: $REMOTE"

# 임시 파일로 다운로드
TEMP_FILE=$(mktemp)
trap "rm -f '$TEMP_FILE'" EXIT

if curl -fsSL --max-time 10 "$REMOTE" -o "$TEMP_FILE" 2>/dev/null; then
  # JSON 유효성 검사
  if ! jq empty "$TEMP_FILE" 2>/dev/null; then
    echo "[glowbie-hub] 원격 파일이 유효한 JSON이 아닙니다."
    echo "{\"time\":\"$(date -u +%Y-%m-%dT%H:%M:%SZ)\",\"action\":\"hub-update\",\"error\":\"Invalid JSON\"}" >> "$ERRORS_LOG"
    exit 1
  fi

  REMOTE_V=$(jq -r '.v // 0' "$TEMP_FILE")
  LOCAL_V=$(jq -r '.v // 0' "$HUB_FILE")

  if [ "$REMOTE_V" != "$LOCAL_V" ]; then
    # 버전이 다르면 덮어쓰기
    cp "$TEMP_FILE" "$HUB_FILE"
    echo "[glowbie-hub] hub.json 업데이트 완료 (v${LOCAL_V} → v${REMOTE_V})"
  else
    # 버전이 같으면 updated만 갱신
    TODAY=$(date -u +%Y-%m-%d)
    jq --arg d "$TODAY" '.updated = $d' "$HUB_FILE" > "$TEMP_FILE" \
      && mv "$TEMP_FILE" "$HUB_FILE"
    echo "[glowbie-hub] 이미 최신 버전입니다 (v${LOCAL_V}). updated 갱신됨."
  fi

  # 소스 수 출력
  SOURCE_COUNT=$(jq '.hub | length' "$HUB_FILE")
  echo "[glowbie-hub] 등록된 소스: ${SOURCE_COUNT}개"

else
  ERROR_MSG="Network error or timeout"
  echo "[glowbie-hub] 원격 fetch 실패: $ERROR_MSG"
  echo "[glowbie-hub] 기존 hub.json 유지됨."

  # 에러 로그 기록
  mkdir -p "$(dirname "$ERRORS_LOG")"
  echo "{\"time\":\"$(date -u +%Y-%m-%dT%H:%M:%SZ)\",\"action\":\"hub-update\",\"error\":\"$ERROR_MSG\"}" >> "$ERRORS_LOG"
fi
