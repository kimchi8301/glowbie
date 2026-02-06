#!/usr/bin/env bash
set -euo pipefail

# Glowbie GC (Garbage Collection) 분석 스크립트 (Linux/macOS)
# 삭제 후보를 분석하여 gc-result.json 생성
# 실제 삭제는 수행하지 않음 (에이전트가 user confirm 후 실행)

PROJECT_ROOT="${CLAUDE_PROJECT_DIR:-.}"
GLOWBIE_DIR="$PROJECT_ROOT/.claude/glowbie"
REGISTRY_FILE="$GLOWBIE_DIR/registry.json"
GC_RESULT_FILE="$GLOWBIE_DIR/gc-result.json"

# registry.json 존재 확인
if [ ! -f "$REGISTRY_FILE" ]; then
  echo "[glowbie-gc] registry.json이 없습니다. /glowbie-init을 먼저 실행하세요."
  exit 1
fi

# jq 필요
if ! command -v jq &>/dev/null; then
  echo "[glowbie-gc] jq가 필요합니다. 설치 후 다시 시도하세요."
  exit 1
fi

echo "[glowbie-gc] GC 분석 시작..."

# registry 읽기
N=$(jq -r '.n // 0' "$REGISTRY_FILE")
GC_THRESHOLD=$(jq -r '.gc // 50' "$REGISTRY_FILE")

echo "[glowbie-gc] 현재 호출 횟수: ${N}회"
echo "[glowbie-gc] GC 임계값: ${GC_THRESHOLD}회"

# 삭제 기준:
# - uses < 3
# - (n - last) > 50
# - score < 2.5
# - pinned != true

# 삭제 후보 추출
DELETE_CANDIDATES=$(jq --argjson n "$N" '
  .items | to_entries | map(
    select(
      .value[2] < 3 and
      ($n - .value[3]) > 50 and
      .value[4] < 2.5 and
      .value[6] != true
    ) | {
      name: .key,
      uses: .value[2],
      gap: ($n - .value[3]),
      score: .value[4]
    }
  )
' "$REGISTRY_FILE")

# Top 3 추출 (uses 기준 정렬)
TOP3=$(jq '
  .items | to_entries | sort_by(-.value[2]) | .[0:3] | map(.key)
' "$REGISTRY_FILE")

# 삭제 후보 수
CANDIDATE_COUNT=$(echo "$DELETE_CANDIDATES" | jq 'length')

echo "[glowbie-gc] 삭제 후보: ${CANDIDATE_COUNT}개"

# gc-result.json 생성
jq -n \
  --argjson analyzed_at "$N" \
  --argjson top3 "$TOP3" \
  --argjson delete_candidates "$DELETE_CANDIDATES" \
  '{
    analyzed_at: $analyzed_at,
    top3: $top3,
    delete_candidates: $delete_candidates
  }' > "$GC_RESULT_FILE"

echo "[glowbie-gc] gc-result.json 생성 완료"

# 결과 요약
if [ "$CANDIDATE_COUNT" -gt 0 ]; then
  echo ""
  echo "[glowbie-gc] 삭제 후보 목록:"
  echo "$DELETE_CANDIDATES" | jq -r '.[] | "  - \(.name): ★\(.score) #\(.uses) (\(.gap)회 미사용)"'
  echo ""
  echo "[glowbie-gc] ⚠️ 실제 삭제는 /glowbie-status에서 확인 후 진행하세요."
else
  echo "[glowbie-gc] 삭제 후보가 없습니다. 모든 스킬이 활발히 사용 중입니다."
fi

# Top 3 출력
echo ""
echo "[glowbie-gc] Top 3 스킬:"
echo "$TOP3" | jq -r '.[] | "  🏆 \(.)"'
