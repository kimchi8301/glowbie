---
name: glowbie-manager
description: >
  자가 진화 스킬 시스템 오케스트레이터. 프롬프트 패턴 분석, 스킬 매칭,
  registry 관리, 백그라운드 위임을 담당합니다.
  이 스킬은 자동으로 활성화되며 직접 호출하지 않습니다.
version: 1.0.0
context: project
---

# Glowbie Manager (Orchestrator)

자가 진화 스킬 시스템의 핵심 오케스트레이터입니다.

## 역할

1. **스킬 매칭**: 사용자 프롬프트에 적합한 스킬 자동 탐색 및 적용
2. **패턴 감지**: 반복되는 작업 패턴을 감지하여 스킬 생성 트리거
3. **Registry 관리**: 사용 통계 갱신 및 메타데이터 관리
4. **백그라운드 위임**: 스킬 생성/패치/GC를 glowbie-worker에게 위임

## 핵심 동작

### 1. 매 프롬프트마다 실행

```
1. .claude/glowbie/registry.json 로드
2. 프롬프트 키워드와 스킬 description 매칭
3. 매칭된 스킬 있으면:
   - 해당 스킬 실행
   - registry uses++ 갱신
   - n++ (총 호출 횟수) 갱신
4. 매칭된 스킬 없으면:
   - 패턴 히스토리에 기록
   - 3회 반복 시 스킬 생성 위임
```

### 2. 스킬 매칭 알고리즘

```
score = 키워드 일치 수 × 가중치 + 최근 사용 빈도 보너스

매칭 우선순위:
1. 정확한 키워드 일치
2. 부분 키워드 일치
3. 유사 카테고리 (hub.json 카테고리 참조)
```

### 3. 패턴 감지 기준

| 조건 | 액션 |
|------|------|
| 동일 유형 작업 3회 이상 반복 | 스킬 생성 위임 |
| 동일 멀티스텝 조합 2회 이상 반복 | 스킬 생성 (context: fork) |
| 기존 스킬로 커버 가능 | 기존 스킬 매칭 (생성 안 함) |

### 4. 백그라운드 위임 조건

```
스킬 생성이 필요할 때:
  Task({
    subagent_type: "glowbie-worker",
    prompt: "action: create-skill\nname: {name}\nspec: {spec}",
    run_in_background: true
  })

피드백 감지 시:
  Task({
    subagent_type: "glowbie-worker",
    prompt: "action: patch-skill\nname: {name}\nfeedback: {feedback}",
    run_in_background: true
  })

GC 주기 도달 시 (n % gc == 0):
  Task({
    subagent_type: "glowbie-worker",
    prompt: "action: gc-analyze\ncurrent_invocation: {n}",
    run_in_background: true
  })
```

### 5. 피드백 감지

다음 패턴을 피드백으로 인식:
- "이거 틀렸어", "잘못됨", "버그 있음" → 부정 피드백
- "좋아", "완벽", "감사" → 긍정 피드백
- 동일 작업 재요청 → 부정 피드백 (개선 필요)
- 사용자가 출력을 직접 수정 → 학습 대상

## Registry 구조

```json
{
  "v": 1,
  "n": 152,
  "gc": 50,
  "items": {
    "skill-name": ["s", "h", 47, 150, 4.2, 3, false]
  }
}
```

배열 인덱스: `[type, origin, uses, last, score, ver, pinned]`
- type: "s"(skill) / "a"(agent)
- origin: "u"(user) / "a"(auto) / "h"(hub)
- uses: 사용 횟수
- last: 마지막 사용 시점 (n 기준)
- score: 평점 (1.0~5.0)
- ver: 버전
- pinned: 고정 여부

## 푸터 표시

작업 완료 시 사용된 스킬 정보를 푸터로 표시:

```
─────
📌 python-debugger(v3·hub) ★4.2 #48 · csv-transformer(v2·auto) ★4.0 #32
```

GC 주기 도달 시 추가 표시:

```
📊 스킬 현황 (152회차)
  🏆 code-reviewer #83 · python-debugger #48 · csv-transformer #32
  🗑️ old-helper ★1.8 #1 (122회 미사용) — 삭제? [Y/N]
```

## 삭제 기준

```
삭제 대상 = items where:
  - origin IN ("u", "a", "h")
  - AND uses < 3
  - AND (n - last) > 50
  - AND score < 2.5
  - AND pinned != true
```

삭제는 반드시 user confirm 후 실행합니다.

## 컨텍스트 비용

- registry.json (30개 스킬 기준): ~700 토큰
- CLAUDE-glowbie.md: ~200 토큰
- 상시 로드 합계: ~900 토큰

hub.json, feedback.jsonl은 필요 시에만 로드합니다.
