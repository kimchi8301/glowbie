#!/usr/bin/env bash
set -euo pipefail

# Glowbie 프로젝트 탐색 스크립트 (Linux/macOS)
# 프로젝트 컨텍스트를 분석하여 project-context.json 생성

PROJECT_ROOT="${CLAUDE_PROJECT_DIR:-.}"
OUT="$PROJECT_ROOT/.claude/glowbie/project-context.json"

echo "[glowbie] 프로젝트 탐색 시작..."

# --- 헬퍼 함수 ---
has_file() { [ -f "$PROJECT_ROOT/$1" ]; }
has_dir()  { [ -d "$PROJECT_ROOT/$1" ]; }

# --- 언어/프레임워크 감지 ---
langs=()
frameworks=()
pkg_manager=""
project_type="unknown"

# Node.js 계열
if has_file "package.json"; then
  langs+=("javascript")
  if has_file "tsconfig.json"; then
    langs+=("typescript")
  fi
  if has_file "pnpm-lock.yaml"; then pkg_manager="pnpm"
  elif has_file "yarn.lock"; then pkg_manager="yarn"
  elif has_file "bun.lockb"; then pkg_manager="bun"
  else pkg_manager="npm"; fi

  # 프레임워크 감지 (jq 사용 가능 시)
  if command -v jq &>/dev/null; then
    deps=$(jq -r '(.dependencies // {}) + (.devDependencies // {}) | keys[]' "$PROJECT_ROOT/package.json" 2>/dev/null || echo "")
    echo "$deps" | grep -q "^next$"     && frameworks+=("next.js")
    echo "$deps" | grep -q "^nuxt$"     && frameworks+=("nuxt")
    echo "$deps" | grep -q "^react$"    && frameworks+=("react")
    echo "$deps" | grep -q "^vue$"      && frameworks+=("vue")
    echo "$deps" | grep -q "^svelte$"   && frameworks+=("svelte")
    echo "$deps" | grep -q "^angular"   && frameworks+=("angular")
    echo "$deps" | grep -q "^express$"  && frameworks+=("express")
    echo "$deps" | grep -q "^fastify$"  && frameworks+=("fastify")
    echo "$deps" | grep -q "^hono$"     && frameworks+=("hono")
    echo "$deps" | grep -q "^electron$" && frameworks+=("electron")
    echo "$deps" | grep -q "^nest"      && frameworks+=("nestjs")
  fi
fi

# Python
if has_file "requirements.txt" || has_file "pyproject.toml" || has_file "setup.py" || has_file "Pipfile"; then
  langs+=("python")
  if has_file "pyproject.toml"; then
    grep -q "fastapi" "$PROJECT_ROOT/pyproject.toml" 2>/dev/null && frameworks+=("fastapi")
    grep -q "django"  "$PROJECT_ROOT/pyproject.toml" 2>/dev/null && frameworks+=("django")
    grep -q "flask"   "$PROJECT_ROOT/pyproject.toml" 2>/dev/null && frameworks+=("flask")
  fi
  if has_file "requirements.txt"; then
    grep -qi "fastapi" "$PROJECT_ROOT/requirements.txt" 2>/dev/null && frameworks+=("fastapi")
    grep -qi "django"  "$PROJECT_ROOT/requirements.txt" 2>/dev/null && frameworks+=("django")
    grep -qi "flask"   "$PROJECT_ROOT/requirements.txt" 2>/dev/null && frameworks+=("flask")
  fi
fi

# Go
has_file "go.mod" && langs+=("go")

# Rust
has_file "Cargo.toml" && langs+=("rust")

# Java/Kotlin
has_file "pom.xml"          && langs+=("java")
has_file "build.gradle"     && langs+=("java")
has_file "build.gradle.kts" && langs+=("kotlin")

# C#
ls "$PROJECT_ROOT"/*.csproj &>/dev/null 2>&1 && langs+=("csharp")

# Ruby
has_file "Gemfile" && langs+=("ruby")
has_file "Gemfile" && grep -q "rails" "$PROJECT_ROOT/Gemfile" 2>/dev/null && frameworks+=("rails")

# PHP
has_file "composer.json" && langs+=("php")
has_file "composer.json" && grep -q "laravel" "$PROJECT_ROOT/composer.json" 2>/dev/null && frameworks+=("laravel")

# Dart/Flutter
has_file "pubspec.yaml" && langs+=("dart") && frameworks+=("flutter")

# Swift
has_file "Package.swift" && langs+=("swift")

# Elixir
has_file "mix.exs" && langs+=("elixir")

# 중복 제거
langs=($(echo "${langs[@]}" | tr ' ' '\n' | sort -u | tr '\n' ' '))
frameworks=($(echo "${frameworks[@]}" | tr ' ' '\n' | sort -u | tr '\n' ' '))

# --- 디렉토리 패턴 ---
dirs=()
for d in src app lib pages components tests test specs e2e api server client packages apps public static assets cmd internal pkg; do
  has_dir "$d" && dirs+=("$d/")
done

# --- 프로젝트 종류 추론 ---
if has_dir "apps" || has_file "lerna.json" || has_file "pnpm-workspace.yaml" || has_file "nx.json" || has_file "turbo.json"; then
  project_type="monorepo"
elif has_dir "pages" || has_dir "app"; then
  if [[ " ${frameworks[*]} " =~ " next.js " ]] || [[ " ${frameworks[*]} " =~ " nuxt " ]]; then
    project_type="fullstack-web"
  else
    project_type="web-app"
  fi
elif has_dir "src" && has_dir "tests"; then
  project_type="library"
elif has_dir "cmd" || has_dir "internal"; then
  project_type="cli-or-service"
elif has_dir "api" || has_dir "server"; then
  project_type="backend"
fi

# --- 코딩 스타일 ---
indent="unknown"
semicolons="unknown"
quotes="unknown"

if has_file ".editorconfig"; then
  if grep -q "indent_style = tab" "$PROJECT_ROOT/.editorconfig" 2>/dev/null; then
    indent="tab"
  elif grep -q "indent_size" "$PROJECT_ROOT/.editorconfig" 2>/dev/null; then
    size=$(grep "indent_size" "$PROJECT_ROOT/.editorconfig" | head -1 | grep -oE '[0-9]+' | head -1)
    indent="${size:-2} spaces"
  fi
fi

# --- 빌드 도구 ---
build=()
has_file "Dockerfile"          && build+=("docker")
has_file "docker-compose.yml"  && build+=("docker-compose")
has_file "docker-compose.yaml" && build+=("docker-compose")
has_file "Makefile"            && build+=("make")
has_file "vercel.json"         && build+=("vercel")
has_file "netlify.toml"        && build+=("netlify")
has_file "fly.toml"            && build+=("fly.io")
has_file "Procfile"            && build+=("heroku")
(has_file "terraform.tf" || has_dir "terraform") && build+=("terraform")

# --- 테스트 ---
test_frameworks=()
(has_file "jest.config.js" || has_file "jest.config.ts")       && test_frameworks+=("jest")
(has_file "vitest.config.js" || has_file "vitest.config.ts")   && test_frameworks+=("vitest")
(has_file "pytest.ini" || has_file "conftest.py")              && test_frameworks+=("pytest")
(has_file ".mocharc.yml" || has_file ".mocharc.yaml")          && test_frameworks+=("mocha")
(has_file "cypress.config.js" || has_file "cypress.config.ts") && test_frameworks+=("cypress")
has_file "playwright.config.ts"                                && test_frameworks+=("playwright")

# --- CI/CD ---
ci=""
has_dir ".github/workflows"        && ci="github-actions"
has_file ".gitlab-ci.yml"          && ci="gitlab-ci"
has_file "Jenkinsfile"             && ci="jenkins"
has_file ".circleci/config.yml"    && ci="circleci"
has_file "bitbucket-pipelines.yml" && ci="bitbucket"

# --- 모노레포 ---
monorepo=""
has_file "lerna.json"          && monorepo="lerna"
has_file "pnpm-workspace.yaml" && monorepo="pnpm-workspace"
has_file "nx.json"             && monorepo="nx"
has_file "turbo.json"          && monorepo="turborepo"

# --- README 요약 ---
has_readme=false
readme_summary=""
if has_file "README.md"; then
  has_readme=true
  # 첫 번째 비헤더, 비빈줄 추출
  readme_summary=$(sed -n '/^[^#\[]/{ /^$/d; p; q; }' "$PROJECT_ROOT/README.md" 2>/dev/null | head -c 200 || echo "")
fi

# --- Git ---
git_branch=""
if has_dir ".git"; then
  git_branch=$(git -C "$PROJECT_ROOT" branch --show-current 2>/dev/null || echo "")
fi

# --- JSON 출력 ---
to_json_arr() {
  local arr=("$@")
  if [ ${#arr[@]} -eq 0 ]; then echo "[]"; return; fi
  printf '['
  local first=true
  for item in "${arr[@]}"; do
    $first && first=false || printf ','
    printf '"%s"' "$item"
  done
  printf ']'
}

# 디렉토리 생성
mkdir -p "$(dirname "$OUT")"

cat > "$OUT" << JSONEOF
{
  "languages": $(to_json_arr "${langs[@]:-}"),
  "frameworks": $(to_json_arr "${frameworks[@]:-}"),
  "package_manager": "$pkg_manager",
  "project_type": "$project_type",
  "dirs": $(to_json_arr "${dirs[@]:-}"),
  "style": {
    "indent": "$indent",
    "semicolons": "$semicolons",
    "quotes": "$quotes"
  },
  "build": $(to_json_arr "${build[@]:-}"),
  "test": $(to_json_arr "${test_frameworks[@]:-}"),
  "ci": "$ci",
  "has_readme": $has_readme,
  "readme_summary": "$(echo "$readme_summary" | sed 's/"/\\"/g' | tr '\n' ' ')",
  "monorepo": "$monorepo",
  "git_branch": "$git_branch"
}
JSONEOF

echo "[glowbie] 프로젝트 탐색 완료 → project-context.json"

# 탐색 결과 요약
echo ""
echo "[glowbie] 탐색 결과:"
echo "  언어: ${langs[*]:-없음}"
echo "  프레임워크: ${frameworks[*]:-없음}"
echo "  패키지 매니저: ${pkg_manager:-없음}"
echo "  프로젝트 유형: $project_type"
echo "  CI/CD: ${ci:-없음}"
