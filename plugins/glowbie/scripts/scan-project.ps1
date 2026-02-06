# Glowbie 프로젝트 탐색 스크립트 (Windows PowerShell)
# 프로젝트 컨텍스트를 분석하여 project-context.json 생성

$ErrorActionPreference = "Stop"

$ProjectRoot = if ($env:CLAUDE_PROJECT_DIR) { $env:CLAUDE_PROJECT_DIR } else { Get-Location }
$OutFile = Join-Path $ProjectRoot ".claude\glowbie\project-context.json"

Write-Host "[glowbie] 프로젝트 탐색 시작..."

# --- 헬퍼 함수 ---
function Has-File($name) { Test-Path (Join-Path $ProjectRoot $name) -PathType Leaf }
function Has-Dir($name)  { Test-Path (Join-Path $ProjectRoot $name) -PathType Container }

# --- 언어/프레임워크 감지 ---
$langs = [System.Collections.Generic.HashSet[string]]::new()
$frameworks = [System.Collections.Generic.HashSet[string]]::new()
$pkgManager = ""
$projectType = "unknown"

# Node.js 계열
if (Has-File "package.json") {
    [void]$langs.Add("javascript")
    if (Has-File "tsconfig.json") { [void]$langs.Add("typescript") }

    if (Has-File "pnpm-lock.yaml") { $pkgManager = "pnpm" }
    elseif (Has-File "yarn.lock") { $pkgManager = "yarn" }
    elseif (Has-File "bun.lockb") { $pkgManager = "bun" }
    else { $pkgManager = "npm" }

    # 프레임워크 감지
    try {
        $pkg = Get-Content (Join-Path $ProjectRoot "package.json") -Raw | ConvertFrom-Json
        $allDeps = @()
        if ($pkg.dependencies) { $allDeps += $pkg.dependencies.PSObject.Properties.Name }
        if ($pkg.devDependencies) { $allDeps += $pkg.devDependencies.PSObject.Properties.Name }

        if ("next" -in $allDeps) { [void]$frameworks.Add("next.js") }
        if ("nuxt" -in $allDeps) { [void]$frameworks.Add("nuxt") }
        if ("react" -in $allDeps) { [void]$frameworks.Add("react") }
        if ("vue" -in $allDeps) { [void]$frameworks.Add("vue") }
        if ("svelte" -in $allDeps) { [void]$frameworks.Add("svelte") }
        if ("angular" -in ($allDeps -match "^angular")) { [void]$frameworks.Add("angular") }
        if ("express" -in $allDeps) { [void]$frameworks.Add("express") }
        if ("fastify" -in $allDeps) { [void]$frameworks.Add("fastify") }
        if ("hono" -in $allDeps) { [void]$frameworks.Add("hono") }
        if ("electron" -in $allDeps) { [void]$frameworks.Add("electron") }
        if ($allDeps -match "^@nestjs") { [void]$frameworks.Add("nestjs") }
    } catch { }
}

# Python
if ((Has-File "requirements.txt") -or (Has-File "pyproject.toml") -or (Has-File "setup.py") -or (Has-File "Pipfile")) {
    [void]$langs.Add("python")

    if (Has-File "pyproject.toml") {
        $content = Get-Content (Join-Path $ProjectRoot "pyproject.toml") -Raw -ErrorAction SilentlyContinue
        if ($content -match "fastapi") { [void]$frameworks.Add("fastapi") }
        if ($content -match "django") { [void]$frameworks.Add("django") }
        if ($content -match "flask") { [void]$frameworks.Add("flask") }
    }
    if (Has-File "requirements.txt") {
        $content = Get-Content (Join-Path $ProjectRoot "requirements.txt") -Raw -ErrorAction SilentlyContinue
        if ($content -match "fastapi") { [void]$frameworks.Add("fastapi") }
        if ($content -match "django") { [void]$frameworks.Add("django") }
        if ($content -match "flask") { [void]$frameworks.Add("flask") }
    }
}

# Go
if (Has-File "go.mod") { [void]$langs.Add("go") }

# Rust
if (Has-File "Cargo.toml") { [void]$langs.Add("rust") }

# Java/Kotlin
if (Has-File "pom.xml") { [void]$langs.Add("java") }
if (Has-File "build.gradle") { [void]$langs.Add("java") }
if (Has-File "build.gradle.kts") { [void]$langs.Add("kotlin") }

# C#
if (Get-ChildItem -Path $ProjectRoot -Filter "*.csproj" -ErrorAction SilentlyContinue) { [void]$langs.Add("csharp") }

# Ruby
if (Has-File "Gemfile") {
    [void]$langs.Add("ruby")
    $content = Get-Content (Join-Path $ProjectRoot "Gemfile") -Raw -ErrorAction SilentlyContinue
    if ($content -match "rails") { [void]$frameworks.Add("rails") }
}

# PHP
if (Has-File "composer.json") {
    [void]$langs.Add("php")
    $content = Get-Content (Join-Path $ProjectRoot "composer.json") -Raw -ErrorAction SilentlyContinue
    if ($content -match "laravel") { [void]$frameworks.Add("laravel") }
}

# Dart/Flutter
if (Has-File "pubspec.yaml") { [void]$langs.Add("dart"); [void]$frameworks.Add("flutter") }

# Swift
if (Has-File "Package.swift") { [void]$langs.Add("swift") }

# Elixir
if (Has-File "mix.exs") { [void]$langs.Add("elixir") }

# --- 디렉토리 패턴 ---
$dirs = @()
foreach ($d in @("src", "app", "lib", "pages", "components", "tests", "test", "specs", "e2e", "api", "server", "client", "packages", "apps", "public", "static", "assets", "cmd", "internal", "pkg")) {
    if (Has-Dir $d) { $dirs += "$d/" }
}

# --- 프로젝트 종류 추론 ---
if ((Has-Dir "apps") -or (Has-File "lerna.json") -or (Has-File "pnpm-workspace.yaml") -or (Has-File "nx.json") -or (Has-File "turbo.json")) {
    $projectType = "monorepo"
} elseif ((Has-Dir "pages") -or (Has-Dir "app")) {
    if ($frameworks.Contains("next.js") -or $frameworks.Contains("nuxt")) {
        $projectType = "fullstack-web"
    } else {
        $projectType = "web-app"
    }
} elseif ((Has-Dir "src") -and (Has-Dir "tests")) {
    $projectType = "library"
} elseif ((Has-Dir "cmd") -or (Has-Dir "internal")) {
    $projectType = "cli-or-service"
} elseif ((Has-Dir "api") -or (Has-Dir "server")) {
    $projectType = "backend"
}

# --- 코딩 스타일 ---
$indent = "unknown"
$semicolons = "unknown"
$quotes = "unknown"

if (Has-File ".editorconfig") {
    $content = Get-Content (Join-Path $ProjectRoot ".editorconfig") -Raw -ErrorAction SilentlyContinue
    if ($content -match "indent_style\s*=\s*tab") {
        $indent = "tab"
    } elseif ($content -match "indent_size\s*=\s*(\d+)") {
        $indent = "$($Matches[1]) spaces"
    }
}

# --- 빌드 도구 ---
$build = @()
if (Has-File "Dockerfile") { $build += "docker" }
if ((Has-File "docker-compose.yml") -or (Has-File "docker-compose.yaml")) { $build += "docker-compose" }
if (Has-File "Makefile") { $build += "make" }
if (Has-File "vercel.json") { $build += "vercel" }
if (Has-File "netlify.toml") { $build += "netlify" }
if (Has-File "fly.toml") { $build += "fly.io" }
if (Has-File "Procfile") { $build += "heroku" }
if ((Has-File "terraform.tf") -or (Has-Dir "terraform")) { $build += "terraform" }

# --- 테스트 ---
$testFw = @()
if ((Has-File "jest.config.js") -or (Has-File "jest.config.ts")) { $testFw += "jest" }
if ((Has-File "vitest.config.js") -or (Has-File "vitest.config.ts")) { $testFw += "vitest" }
if ((Has-File "pytest.ini") -or (Has-File "conftest.py")) { $testFw += "pytest" }
if ((Has-File ".mocharc.yml") -or (Has-File ".mocharc.yaml")) { $testFw += "mocha" }
if ((Has-File "cypress.config.js") -or (Has-File "cypress.config.ts")) { $testFw += "cypress" }
if (Has-File "playwright.config.ts") { $testFw += "playwright" }

# --- CI/CD ---
$ci = ""
if (Has-Dir ".github\workflows") { $ci = "github-actions" }
if (Has-File ".gitlab-ci.yml") { $ci = "gitlab-ci" }
if (Has-File "Jenkinsfile") { $ci = "jenkins" }
if (Has-File ".circleci\config.yml") { $ci = "circleci" }
if (Has-File "bitbucket-pipelines.yml") { $ci = "bitbucket" }

# --- 모노레포 ---
$monorepo = ""
if (Has-File "lerna.json") { $monorepo = "lerna" }
if (Has-File "pnpm-workspace.yaml") { $monorepo = "pnpm-workspace" }
if (Has-File "nx.json") { $monorepo = "nx" }
if (Has-File "turbo.json") { $monorepo = "turborepo" }

# --- README 요약 ---
$hasReadme = Has-File "README.md"
$readmeSummary = ""
if ($hasReadme) {
    try {
        $lines = Get-Content (Join-Path $ProjectRoot "README.md") -TotalCount 20 -ErrorAction SilentlyContinue
        $readmeSummary = ($lines | Where-Object { $_ -notmatch "^#" -and $_ -ne "" } | Select-Object -First 1)
        if ($readmeSummary.Length -gt 200) { $readmeSummary = $readmeSummary.Substring(0, 200) }
    } catch { }
}

# --- Git ---
$gitBranch = ""
if (Has-Dir ".git") {
    try {
        $gitBranch = (git -C $ProjectRoot branch --show-current 2>$null)
    } catch { }
}

# --- JSON 출력 ---
$outDir = Split-Path $OutFile -Parent
if (-not (Test-Path $outDir)) {
    New-Item -ItemType Directory -Path $outDir -Force | Out-Null
}

$context = @{
    languages = @($langs)
    frameworks = @($frameworks)
    package_manager = $pkgManager
    project_type = $projectType
    dirs = $dirs
    style = @{
        indent = $indent
        semicolons = $semicolons
        quotes = $quotes
    }
    build = $build
    test = $testFw
    ci = $ci
    has_readme = $hasReadme
    readme_summary = ($readmeSummary -replace '"', '\"')
    monorepo = $monorepo
    git_branch = $gitBranch
}

$context | ConvertTo-Json -Depth 5 | Out-File $OutFile -Encoding utf8NoBOM

Write-Host "[glowbie] 프로젝트 탐색 완료 → project-context.json"

# 탐색 결과 요약
Write-Host ""
Write-Host "[glowbie] 탐색 결과:"
Write-Host "  언어: $($langs -join ', ')"
Write-Host "  프레임워크: $($frameworks -join ', ')"
Write-Host "  패키지 매니저: $pkgManager"
Write-Host "  프로젝트 유형: $projectType"
Write-Host "  CI/CD: $ci"
