---
description: 자가 진화 스킬 시스템 초기화. 최초 설치 후 또는 새 프로젝트에서 실행하세요.
argument-hint: [--force]
---

# Glowbie Init

자가 진화 스킬 시스템을 현재 프로젝트에 초기화합니다.

## 실행 순서

1. `.claude/glowbie/` 디렉토리 및 하위 디렉토리 생성
2. `registry.json` 초기화 (경량 메타데이터 저장소)
3. `hub.json` 시드 생성 (참조 허브 소스 목록)
4. `CLAUDE-glowbie.md` 생성 (오케스트레이터 지침)
5. **CLAUDE.md 존재 여부 확인**
   - **있음** → glowbie 참조 라인만 추가 (기존 내용 보존)
   - **없음** → 프로젝트 탐색 → 지능형 CLAUDE.md 자동 생성
6. 기존 `.claude/skills/` 스캔 → registry 등록

## 사용법

```
/glowbie-init          # 기본 초기화
/glowbie-init --force  # 기존 설정 덮어쓰기
```

## 실행 지침

1. 플랫폼 감지 (Windows / Linux / macOS)
2. 해당 플랫폼의 init 스크립트 실행:
   - Windows: `${CLAUDE_PLUGIN_ROOT}/scripts/init.ps1`
   - Linux/macOS: `${CLAUDE_PLUGIN_ROOT}/scripts/init.sh`
3. 인자로 `--force`가 전달되면 스크립트에 `-Force` 플래그 전달
4. 스크립트 실행 결과에 `__NEEDS_CLAUDE_MD_GENERATION__`이 포함되면:
   - `.claude/glowbie/project-context.json` 읽기
   - 템플릿에 따라 CLAUDE.md 생성
   - `project-context.json` 삭제

## CLAUDE.md 생성 템플릿

project-context.json을 기반으로 아래 구조로 생성:

```markdown
# {프로젝트명}

{README에서 추출한 1줄 설명}

## Tech Stack
- Languages: {languages}
- Frameworks: {frameworks}
- Package Manager: {package_manager}
- Build: {build 도구들}
- Test: {test 프레임워크들}
- CI: {ci}

## Project Structure
- Type: {project_type}
- Key directories: {dirs 목록}

## Code Style
- Indent: {indent}
- Semicolons: {semicolons}
- Quotes: {quotes}

## Development
- `{package_manager} install` — 의존성 설치
- `{package_manager} run dev` — 개발 서버
- `{package_manager} run test` — 테스트
- `{package_manager} run build` — 빌드

## Self-Evolving Skill System
.claude/glowbie/CLAUDE-glowbie.md 파일의 지침을 따르세요.
```

빈 섹션은 생략하고, 존재하는 항목만 포함합니다.

## 완료 메시지

초기화 완료 후 표시:

```
✅ Glowbie 시스템 초기화 완료

📁 생성된 파일:
  - .claude/glowbie/registry.json
  - .claude/glowbie/hub.json
  - .claude/glowbie/CLAUDE-glowbie.md
  - CLAUDE.md (신규 생성 또는 업데이트)

📊 기존 스킬 {N}개 등록됨

💡 사용법:
  - /glowbie-status: 현황 확인
  - /glowbie-hub: 허브 관리
```
