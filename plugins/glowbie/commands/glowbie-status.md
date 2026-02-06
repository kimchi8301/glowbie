---
description: 자가 진화 스킬 시스템 현황 및 통계를 표시합니다.
argument-hint: [--verbose|-v]
---

# Glowbie Status

스킬/에이전트 현황 및 통계를 표시합니다.

## 사용법

```
/glowbie-status          # 기본 현황
/glowbie-status -v       # 상세 현황 (모든 스킬 목록)
```

## 실행 지침

1. `.claude/glowbie/registry.json` 읽기
2. `.claude/glowbie/hub.json` 읽기 (마지막 업데이트 시간)
3. `.claude/glowbie/gc-result.json` 읽기 (있으면)
4. 통계 계산 및 표시

## 기본 출력 형식

```
📊 Glowbie 시스템 현황

📈 통계
  총 호출: {n}회
  GC 주기: {gc}회마다 (다음: {gc - (n % gc)}회 후)

🏆 Top 5 스킬
  1. code-reviewer    ★4.8  #83  (hub)
  2. python-debugger  ★4.2  #48  (hub)
  3. csv-transformer  ★4.0  #32  (auto)
  4. json-formatter   ★3.8  #25  (user)
  5. api-caller       ★3.5  #18  (auto)

📦 스킬 분포
  - 총 스킬: {total}개
  - Hub 참조: {hub_count}개
  - 자동 생성: {auto_count}개
  - 사용자: {user_count}개
  - 고정됨: {pinned_count}개

🌐 Hub 상태
  마지막 업데이트: {updated}
  등록된 소스: {hub_count}개

{gc-result.json이 있고 delete_candidates가 있으면}
⚠️ 삭제 대기 중: {count}개 스킬
  /glowbie-status -v 로 상세 확인
```

## 상세 출력 형식 (-v)

```
📊 Glowbie 시스템 현황 (상세)

📈 통계
  총 호출: {n}회
  GC 주기: {gc}회마다

📋 전체 스킬 목록 ({total}개)

  # | 이름                | 점수  | 사용  | 마지막  | 버전 | 유형 | 고정
  --|---------------------|-------|-------|---------|------|------|-----
  1 | code-reviewer       | ★4.8  | #83   | 152회차 | v5   | hub  | 📌
  2 | python-debugger     | ★4.2  | #48   | 150회차 | v3   | hub  |
  3 | csv-transformer     | ★4.0  | #32   | 148회차 | v2   | auto |
  ...

{gc-result.json이 있고 delete_candidates가 있으면}
🗑️ 삭제 후보 ({count}개)

  # | 이름          | 점수  | 사용  | 미사용   | 이유
  --|---------------|-------|-------|----------|------------------
  1 | old-helper    | ★1.8  | #1    | 122회    | 낮은 점수, 미사용
  2 | xml-formatter | ★2.1  | #2    | 80회     | 낮은 점수, 미사용

  삭제하시겠습니까?
  [1] 전체 삭제
  [2] 개별 선택
  [3] 전체 유지
  [4] 취소 + 고정 설정

🌐 Hub 소스 목록

  카테고리  | 소스
  ----------|---------------------------
  general   | anthropics/skills
  security  | trailofbits/agent-skills
  frontend  | vercel-labs/agent-skills
  ...
```

## 삭제 확인 처리

사용자가 삭제를 선택하면:

1. **전체 삭제**: 모든 delete_candidates 삭제
2. **개별 선택**: 각 항목에 대해 Y/N 확인
3. **전체 유지**: gc-result.json 삭제, 다음 GC까지 유예
4. **취소 + 고정**: 해당 스킬들을 pinned=true로 설정

삭제 실행:
- `.claude/skills/{name}/` 디렉토리 삭제
- registry.json에서 항목 제거
- gc-result.json 삭제

## 에러 처리

- registry.json 없음: "Glowbie 시스템이 초기화되지 않았습니다. /glowbie-init을 실행하세요."
- JSON 파싱 실패: "registry.json이 손상되었습니다. /glowbie-init --force로 재초기화하세요."
