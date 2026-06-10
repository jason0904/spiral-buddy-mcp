# Claude Configs — 설치 스크립트
# 새 PC에서: git clone 후 PowerShell에서 .\install.ps1 실행
# 전제: Node.js, git 설치되어 있어야 함

param(
    [string]$VaultPath = "",    # Obsidian Vault 경로 (비우면 질문함)
    [string]$VaultName = "",    # Vault 이름 (비우면 질문함)
    [string]$RoadmapRoot = ""   # 로드맵 루트 경로 (비우면 질문함, Enter 시 Vault 안에 생성)
)

$ErrorActionPreference = "Stop"
$scriptDir = Split-Path -Parent $MyInvocation.MyCommand.Path
$userProfile = $env:USERPROFILE
$configPath = "$scriptDir\config.json"
$mcpDir = "$scriptDir\mcp"

Write-Host "`n=== Claude Configs 설치 ===" -ForegroundColor Cyan

# --- config.json 로드 ---
if (Test-Path $configPath) {
    Write-Host "  config.json 발견 — 저장된 설정을 불러옵니다." -ForegroundColor DarkGray
    $savedConfig = Get-Content $configPath -Raw | ConvertFrom-Json
    if (-not $VaultPath -and $savedConfig.vaultPath) { $VaultPath = $savedConfig.vaultPath }
    if (-not $VaultName -and $savedConfig.vaultName) { $VaultName = $savedConfig.vaultName }
    if (-not $RoadmapRoot -and $savedConfig.roadmapRoot) { $RoadmapRoot = $savedConfig.roadmapRoot }
}

# --- 입력값 수집 ---
if (-not $VaultPath) {
    $VaultPath = Read-Host "Obsidian Vault 경로 (예: C:\Users\YourName\Documents\Obsidian Vault)"
}
if (-not $VaultName) {
    $VaultName = Read-Host "Vault 이름 (예: Obsidian Vault)"
}
if (-not $RoadmapRoot) {
    Write-Host ""
    Write-Host "  [로드맵 루트란?]" -ForegroundColor Cyan
    Write-Host "  내가 만든 학습 로드맵(.md 챕터 모음 폴더)들을 모아두는 디렉토리입니다."
    Write-Host "  설정하면 spiral_list_roadmaps에 'Local' 로드맵으로 표시됩니다."
    Write-Host "  로컬 로드맵을 안 써도 노트 저장 등 나머지 기능은 그대로 동작합니다."
    $RoadmapRoot = Read-Host "  로드맵 루트 경로 (Enter = Vault 안에 spiral-roadmaps 사용)"
    if (-not $RoadmapRoot) { $RoadmapRoot = "$VaultPath\spiral-roadmaps" }
}

# 경로를 입력했는데 없으면 생성 (존재하지 않으면 MCP 시작 시 에러남)
if ($RoadmapRoot -and -not (Test-Path $RoadmapRoot)) {
    New-Item -ItemType Directory -Force $RoadmapRoot | Out-Null
    Write-Host "  ✓ 로드맵 루트 생성: $RoadmapRoot" -ForegroundColor DarkGray
}

# --- config.json 저장 ---
@{ vaultPath = $VaultPath; vaultName = $VaultName; roadmapRoot = $RoadmapRoot } | ConvertTo-Json | Out-File $configPath -Encoding utf8
Write-Host "  ✓ config.json 저장됨" -ForegroundColor DarkGray

# --- Node.js 경로 감지 ---
# PowerShell 5.1 호환 (?. 연산자 사용 금지)
$nodeCmd = Get-Command node -ErrorAction SilentlyContinue
$nodePath = if ($nodeCmd) { $nodeCmd.Source } else { $null }
if (-not $nodePath) {
    Write-Host "❌ Node.js를 찾을 수 없습니다. https://nodejs.org 에서 설치 후 다시 실행하세요." -ForegroundColor Red
    exit 1
}
Write-Host "  Node.js: $nodePath" -ForegroundColor DarkGray

# --- 1. MCP 의존성 설치 ---
Write-Host "`n[1/4] MCP 의존성 설치 (npm install)..." -ForegroundColor Yellow
Push-Location $mcpDir
try {
    npm install --prefer-offline 2>&1 | Out-Null
    if (-not $?) { npm install 2>&1 | Out-Null }
} finally {
    Pop-Location
}
$tsxPath = "$mcpDir\node_modules\tsx\dist\cli.mjs"
if (-not (Test-Path $tsxPath)) {
    Write-Host "❌ npm install 실패. 인터넷 연결 확인 후 다시 시도하세요." -ForegroundColor Red
    exit 1
}
Write-Host "  ✓ node_modules 준비 완료"

# --- 2. 글로벌 에이전트 / 스킬 ---
Write-Host "`n[2/4] 글로벌 에이전트 / 스킬 설치..." -ForegroundColor Yellow
$agentsDir = "$userProfile\.claude\agents"
$skillsDir  = "$userProfile\.claude\skills\spiral-buddy"
New-Item -ItemType Directory -Force $agentsDir | Out-Null
New-Item -ItemType Directory -Force $skillsDir  | Out-Null
Copy-Item "$scriptDir\global\agents\spiral-buddy.md" "$agentsDir\spiral-buddy.md" -Force
Copy-Item "$scriptDir\global\skills\spiral-buddy\SKILL.md" "$skillsDir\SKILL.md"  -Force
Write-Host "  ✓ ~/.claude/agents/spiral-buddy.md"
Write-Host "  ✓ ~/.claude/skills/spiral-buddy/SKILL.md"

# --- 플레이스홀더 치환 헬퍼 ---
function Resolve-Template([string]$content) {
    # JSON 원문에서 \ 하나는 \\ 로 표기되어야 함 (.NET regex 치환에서 '\\'는 리터럴 2글자)
    $nodeEsc = $nodePath  -replace '\\', '\\'
    $mcpEsc  = $mcpDir    -replace '\\', '\\'
    $vaultEsc = $VaultPath -replace '\\', '\\'
    $roadmapEsc = $RoadmapRoot -replace '\\', '\\'
    $content = $content -replace '%%NODE_PATH%%',  $nodeEsc
    $content = $content -replace '%%MCP_DIR%%',    $mcpEsc
    $content = $content -replace '%%VAULT_PATH%%', $vaultEsc
    $content = $content -replace '%%VAULT_NAME%%', $VaultName
    $content = $content -replace '%%ROADMAP_ROOT%%', $roadmapEsc
    return $content
}

# --- 3. Claude Desktop config ---
Write-Host "`n[3/4] Claude Desktop 설정 적용..." -ForegroundColor Yellow
$desktopConfigDir = "$env:APPDATA\Claude"
New-Item -ItemType Directory -Force $desktopConfigDir | Out-Null
$targetPath = "$desktopConfigDir\claude_desktop_config.json"

$rendered = Resolve-Template (Get-Content "$scriptDir\desktop\claude_desktop_config.json" -Raw)

if (Test-Path $targetPath) {
    Write-Host "  기존 파일 발견 — mcpServers 항목만 병합합니다"
    $existing  = Get-Content $targetPath -Raw | ConvertFrom-Json
    $newConfig = $rendered | ConvertFrom-Json
    if (-not $existing.mcpServers) {
        $existing | Add-Member -NotePropertyName "mcpServers" -NotePropertyValue $newConfig.mcpServers
    } else {
        $existing.mcpServers | Add-Member -NotePropertyName "spiral_buddy" -NotePropertyValue $newConfig.mcpServers.spiral_buddy -Force
    }
    $existing | ConvertTo-Json -Depth 10 | Out-File $targetPath -Encoding utf8
} else {
    $rendered | Out-File $targetPath -Encoding utf8
}
Write-Host "  ✓ $targetPath"

# --- 4. 프로젝트 .mcp.json (선택) ---
Write-Host "`n[4/4] Claude Code 프로젝트 설정 적용..." -ForegroundColor Yellow
$applyProject = Read-Host "  특정 프로젝트에 .mcp.json을 배포할까요? (y/N)"
if ($applyProject -eq 'y' -or $applyProject -eq 'Y') {
    $projectPath = Read-Host "  프로젝트 경로 (예: C:\Projects\my-project)"
    $claudeDir = "$projectPath\.claude"
    New-Item -ItemType Directory -Force "$claudeDir\agents" | Out-Null

    $mcpContent = Resolve-Template (Get-Content "$scriptDir\projects\iq-spiral-buddy\.mcp.json" -Raw)
    $mcpContent | Out-File "$claudeDir\.mcp.json" -Encoding utf8

    Copy-Item "$scriptDir\projects\iq-spiral-buddy\agents\spiral-buddy.md"  "$claudeDir\agents\spiral-buddy.md" -Force
    Copy-Item "$scriptDir\projects\iq-spiral-buddy\settings\settings.json"  "$claudeDir\settings.json" -Force
    Write-Host "  ✓ $claudeDir\.mcp.json"
    Write-Host "  ✓ $claudeDir\agents\spiral-buddy.md"
    Write-Host "  ✓ $claudeDir\settings.json"
}

# --- 완료 ---
Write-Host "`n=== 설치 완료 ===" -ForegroundColor Green
Write-Host "Claude Desktop을 재시작하면 spiral_buddy MCP가 연결됩니다."
