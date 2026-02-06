---
description: 참조 허브 관리 (조회, 업데이트, 로컬 소스 추가)
argument-hint: <status|update|local-add <repo>|local-remove <repo>>
---

# Glowbie Hub

참조 허브를 관리합니다. 허브는 검증된 스킬 소스 목록을 제공합니다.

## 사용법

```
/glowbie-hub status                    # 허브 현황 조회
/glowbie-hub update                    # 원격 허브 즉시 업데이트
/glowbie-hub local-add owner/repo      # 로컬 허브에 소스 추가
/glowbie-hub local-remove owner/repo   # 로컬 허브에서 소스 제거
```

## 하위 명령어

### status

허브 현황을 표시합니다.

**출력 형식:**
```
🌐 Glowbie Hub 현황

📅 상태
  마지막 업데이트: {updated}
  원격 URL: {remote || "설정 안 됨"}
  자동 업데이트: {remote ? "3일마다" : "수동"}

📦 글로벌 허브 (hub.json)
  카테고리  | 소스
  ----------|---------------------------
  general   | anthropics/skills
  security  | trailofbits/agent-skills
  frontend  | vercel-labs/agent-skills
  db        | supabase/agent-skills
  infra     | aws-samples/aws-agent-skills
  infra     | hashicorp/agent-skills
  ml        | huggingface/agent-skills
  catalog   | VoltAgent/awesome-agent-skills

{hub.local.json이 있으면}
📦 로컬 허브 (hub.local.json) — 우선 적용
  카테고리  | 소스
  ----------|---------------------------
  internal  | my-org/internal-skills
  devops    | my-org/devops-agents
```

---

### update

원격 허브를 즉시 업데이트합니다.

**처리 순서:**

1. `.claude/glowbie/hub.json`의 `remote` URL 확인
2. remote가 비어있으면:
   ```
   ⚠️ 원격 URL이 설정되지 않았습니다.
   hub.json의 "remote" 필드를 설정하거나, 수동으로 관리하세요.
   ```
3. 원격 fetch 시도
4. 성공 시:
   ```
   ✅ Hub 업데이트 완료
     버전: v{old} → v{new}
     소스 수: {count}개
   ```
5. 실패 시:
   ```
   ❌ Hub 업데이트 실패
     오류: {error_message}
     기존 hub.json 유지됨
   ```

---

### local-add

로컬 허브에 소스를 추가합니다.

**입력:** `owner/repo` 형식의 GitHub 저장소

**처리 순서:**

1. `.claude/glowbie/hub.local.json` 확인 (없으면 생성)
2. 카테고리 입력 요청:
   ```
   카테고리를 선택하세요:
   [1] general
   [2] security
   [3] frontend
   [4] db
   [5] infra
   [6] ml
   [7] custom (직접 입력)
   ```
3. hub.local.json에 추가:
   ```json
   {
     "hub": [
       ["category", "owner/repo"]
     ]
   }
   ```
4. 완료 메시지:
   ```
   ✅ 로컬 허브에 추가됨
     카테고리: {category}
     소스: {owner/repo}

   💡 로컬 허브는 글로벌 허브보다 우선 적용됩니다.
   ```

---

### local-remove

로컬 허브에서 소스를 제거합니다.

**처리 순서:**

1. `.claude/glowbie/hub.local.json` 확인
2. 해당 소스 존재 확인
3. 제거 및 저장
4. 완료 메시지:
   ```
   ✅ 로컬 허브에서 제거됨: {owner/repo}
   ```

---

## Hub 구조

### hub.json (글로벌)

```json
{
  "v": 2,
  "updated": "2026-02-05",
  "remote": "https://raw.githubusercontent.com/.../hub.json",
  "hub": [
    ["category", "owner/repo"],
    ...
  ]
}
```

- `v`: 버전 (원격 비교용)
- `updated`: 마지막 업데이트 날짜
- `remote`: 원격 업데이트 URL (비어있으면 수동 관리)
- `hub`: [카테고리, GitHub 저장소] 배열

### hub.local.json (로컬)

```json
{
  "hub": [
    ["category", "owner/repo"],
    ...
  ]
}
```

- 시스템이 자동 수정하지 않음
- 사용자가 직접 관리
- 글로벌 허브보다 우선 적용

## 로딩 순서

스킬 생성 시 참조 순서:
1. `hub.local.json` (사용자 우선)
2. `hub.json` (글로벌)
3. 자체 생성 (매칭 없을 때)

## 카테고리 목록

| 카테고리 | 설명 |
|----------|------|
| general | 범용 스킬 |
| security | 보안 관련 |
| frontend | 프론트엔드 (React, Vue, etc.) |
| db | 데이터베이스 |
| infra | 인프라/DevOps |
| ml | 머신러닝/AI |
| 3d | 3D 그래픽 |
| review | 코드 리뷰 |
| catalog | 스킬 카탈로그/모음집 |
| custom | 사용자 정의 |
