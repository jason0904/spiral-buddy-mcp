# Claude Configs — 설치 스크립트
# 새 PC에서: git clone 후 PowerShell에서 .\install.ps1 실행
# 전제: Node.js, git 설치되어 있어야 함

param(
    [string]$SpiralRepoPath = "",   # iq-spiral-buddy 레포 경로 (비우면 질문함)
    [string]$VaultPath = "",        # Obsidian Vault 경로 (비우면 질문함)
    [string]$VaultName = ""         # Vault 이름 (비우면 질문함)
)

$ErrorActionPreference = "Stop"
$scriptDir = Split-Path -Parent $MyInvocation.MyCommand.Path
$userProfile = $env:USERPROFILE

Write-Host "`n=== Claude Configs 설치 ===" -ForegroundColor Cyan

# --- 입력값 수집 ---
if (-not $SpiralRepoPath) {
    $SpiralRepoPath = Read-Host "iq-spiral-buddy 레포 경로 (예: C:\Projects\iq-spiral-buddy)"
}
if (-not $VaultPath) {
    $VaultPath = Read-Host "Obsidian Vault 경로 (예: C:\Users\YourName\Documents\Obsidian Vault)"
}
if (-not $VaultName) {
    $VaultName = Read-Host "Vault 이름 (예: Obsidian Vault)"
}

# --- 1. 글로벌 에이전트 ---
Write-Host "`n[1/4] 글로벌 에이전트 설치..." -ForegroundColor Yellow
$agentsDir = "$userProfile\.claude\agents"
New-Item -ItemType Directory -Force $agentsDir | Out-Null
Copy-Item "$scriptDir\global\agents\spiral-buddy.md" "$agentsDir\spiral-buddy.md" -Force
Write-Host "  ✓ ~/.claude/agents/spiral-buddy.md"

# --- 2. 글로벌 스킬 ---
Write-Host "`n[2/4] 글로벌 스킬 설치..." -ForegroundColor Yellow
$skillsDir = "$userProfile\.claude\skills"
New-Item -ItemType Directory -Force $skillsDir | Out-Null
Copy-Item "$scriptDir\global\skills\spiral-buddy.md" "$skillsDir\spiral-buddy.md" -Force
Write-Host "  ✓ ~/.claude/skills/spiral-buddy.md"

# --- 3. C:\mcp-spiral junction 생성 ---
Write-Host "`n[3/4] C:\mcp-spiral junction 생성..." -ForegroundColor Yellow
if (Test-Path "C:\mcp-spiral") {
    Write-Host "  이미 존재함, 건너뜀"
} else {
    cmd /c "mklink /J C:\mcp-spiral `"$SpiralRepoPath`"" | Out-Null
    Write-Host "  ✓ C:\mcp-spiral -> $SpiralRepoPath"
}

# --- 4. Claude Desktop config ---
Write-Host "`n[4/4] Claude Desktop 설정 적용..." -ForegroundColor Yellow
$desktopConfigDir = "$env:APPDATA\Claude"
New-Item -ItemType Directory -Force $desktopConfigDir | Out-Null

$config = Get-Content "$scriptDir\desktop\claude_desktop_config.json" -Raw
$config = $config -replace '%%USERPROFILE%%', ($userProfile -replace '\\', '\\')
$config = $config -replace '%%VAULT_PATH%%', ($VaultPath -replace '\\', '\\')
$config = $config -replace '%%VAULT_NAME%%', $VaultName

# 기존 파일이 있으면 mcpServers만 병합
$targetPath = "$desktopConfigDir\claude_desktop_config.json"
if (Test-Path $targetPath) {
    Write-Host "  기존 claude_desktop_config.json 발견 — mcpServers 항목만 추가합니다"
    $existing = Get-Content $targetPath -Raw | ConvertFrom-Json
    $newConfig = $config | ConvertFrom-Json
    # mcpServers 병합
    if (-not $existing.mcpServers) {
        $existing | Add-Member -NotePropertyName "mcpServers" -NotePropertyValue $newConfig.mcpServers
    } else {
        $existing.mcpServers | Add-Member -NotePropertyName "spiral_buddy" -NotePropertyValue $newConfig.mcpServers.spiral_buddy -Force
    }
    $existing | ConvertTo-Json -Depth 10 | Out-File $targetPath -Encoding utf8
} else {
    $config | Out-File $targetPath -Encoding utf8
}
Write-Host "  ✓ $targetPath"

# --- 완료 ---
Write-Host "`n=== 설치 완료 ===" -ForegroundColor Green
Write-Host "Claude Desktop을 재시작하면 spiral_buddy MCP가 연결됩니다."
Write-Host ""
Write-Host "프로젝트별 설정 (.claude/ 폴더)은 projects/ 디렉토리를 참고하세요."
Write-Host "  예) iq-spiral-buddy: projects\iq-spiral-buddy\ 의 파일을 해당 레포 .claude\ 에 복사"
