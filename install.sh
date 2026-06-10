#!/bin/bash
# Claude Configs — macOS 설치 스크립트
# 새 PC에서: git clone 후 bash install.sh 실행
# 전제: Node.js 설치되어 있어야 함 (brew install node 권장)

set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
CONFIG_PATH="$SCRIPT_DIR/config.json"
MCP_DIR="$SCRIPT_DIR/mcp"

echo ""
echo "=== Claude Configs 설치 (macOS) ==="

# --- config.json 로드 ---
VAULT_PATH=""
VAULT_NAME=""
ROADMAP_ROOT=""

if [ -f "$CONFIG_PATH" ]; then
    echo "  config.json 발견 — 저장된 설정을 불러옵니다."
    VAULT_PATH=$(python3 -c "import json; d=json.load(open('$CONFIG_PATH')); print(d.get('vaultPath',''))")
    VAULT_NAME=$(python3 -c "import json; d=json.load(open('$CONFIG_PATH')); print(d.get('vaultName',''))")
    ROADMAP_ROOT=$(python3 -c "import json; d=json.load(open('$CONFIG_PATH')); print(d.get('roadmapRoot',''))")
fi

# --- 입력값 수집 ---
read -p "Obsidian Vault 경로 [${VAULT_PATH:-예: /Users/yourname/Documents/Obsidian Vault}]: " INPUT
[ -n "$INPUT" ] && VAULT_PATH="$INPUT"

read -p "Vault 이름 [${VAULT_NAME:-예: Obsidian Vault}]: " INPUT
[ -n "$INPUT" ] && VAULT_NAME="$INPUT"

echo ""
echo "  [로드맵 루트란?]"
echo "  내가 만든 학습 로드맵(.md 챕터 모음 폴더)들을 모아두는 디렉토리입니다."
echo "  설정하면 spiral_list_roadmaps에 'Local' 로드맵으로 표시됩니다."
echo "  로컬 로드맵을 안 써도 노트 저장 등 나머지 기능은 그대로 동작합니다."
read -p "  로드맵 루트 경로 [${ROADMAP_ROOT:-Enter = Vault 안에 spiral-roadmaps 사용}]: " INPUT
[ -n "$INPUT" ] && ROADMAP_ROOT="$INPUT"
[ -z "$ROADMAP_ROOT" ] && ROADMAP_ROOT="$VAULT_PATH/spiral-roadmaps"

# 경로를 입력했는데 없으면 생성 (존재하지 않으면 MCP 시작 시 에러남)
if [ -n "$ROADMAP_ROOT" ] && [ ! -d "$ROADMAP_ROOT" ]; then
    mkdir -p "$ROADMAP_ROOT"
    echo "  ✓ 로드맵 루트 생성: $ROADMAP_ROOT"
fi

# --- config.json 저장 ---
python3 -c "
import json
data = {'vaultPath': '$VAULT_PATH', 'vaultName': '$VAULT_NAME', 'roadmapRoot': '$ROADMAP_ROOT'}
with open('$CONFIG_PATH', 'w') as f:
    json.dump(data, f, indent=2, ensure_ascii=False)
print('  ✓ config.json 저장됨')
"

# --- Node.js 경로 감지 ---
NODE_PATH=$(which node 2>/dev/null || echo "")
if [ -z "$NODE_PATH" ]; then
    echo "❌ Node.js를 찾을 수 없습니다. brew install node 후 다시 실행하세요."
    exit 1
fi
echo "  Node.js: $NODE_PATH"

# --- 1. MCP 의존성 설치 ---
echo ""
echo "[1/4] MCP 의존성 설치 (npm install)..."
cd "$MCP_DIR"
npm install --prefer-offline 2>/dev/null || npm install
cd "$SCRIPT_DIR"

TSX_PATH="$MCP_DIR/node_modules/tsx/dist/cli.mjs"
if [ ! -f "$TSX_PATH" ]; then
    echo "❌ npm install 실패. 인터넷 연결 확인 후 다시 시도하세요."
    exit 1
fi
echo "  ✓ node_modules 준비 완료"

# --- 2. 글로벌 에이전트 / 스킬 ---
echo ""
echo "[2/4] 글로벌 에이전트 / 스킬 설치..."
mkdir -p "$HOME/.claude/agents" "$HOME/.claude/skills/spiral-buddy"
cp "$SCRIPT_DIR/global/agents/spiral-buddy.md" "$HOME/.claude/agents/spiral-buddy.md"
cp "$SCRIPT_DIR/global/skills/spiral-buddy/SKILL.md" "$HOME/.claude/skills/spiral-buddy/SKILL.md"
echo "  ✓ ~/.claude/agents/spiral-buddy.md"
echo "  ✓ ~/.claude/skills/spiral-buddy/SKILL.md"

# --- 플레이스홀더 치환 ---
# 주의: 템플릿의 args 경로는 Windows 백슬래시(\\) 기준이므로 macOS에서는 / 로 변환해야 함
# bash 파라미터 치환의 백슬래시 패턴은 macOS 기본 bash 3.2에서 동작이 다르므로 python3 사용
render_template() {
    TEMPLATE_CONTENT="$1" \
    RT_NODE_PATH="$NODE_PATH" \
    RT_MCP_DIR="$MCP_DIR" \
    RT_VAULT_PATH="$VAULT_PATH" \
    RT_VAULT_NAME="$VAULT_NAME" \
    RT_ROADMAP_ROOT="$ROADMAP_ROOT" \
    python3 -c "
import os
c = os.environ['TEMPLATE_CONTENT']
c = c.replace('%%NODE_PATH%%', os.environ['RT_NODE_PATH'])
c = c.replace('%%MCP_DIR%%', os.environ['RT_MCP_DIR'])
c = c.replace('%%VAULT_PATH%%', os.environ['RT_VAULT_PATH'])
c = c.replace('%%VAULT_NAME%%', os.environ['RT_VAULT_NAME'])
c = c.replace('%%ROADMAP_ROOT%%', os.environ['RT_ROADMAP_ROOT'])
c = c.replace(chr(92)*2, '/')
print(c)
"
}

# --- 3. Claude Desktop config ---
echo ""
echo "[3/4] Claude Desktop 설정 적용..."
DESKTOP_CONFIG_DIR="$HOME/Library/Application Support/Claude"
mkdir -p "$DESKTOP_CONFIG_DIR"
TARGET="$DESKTOP_CONFIG_DIR/claude_desktop_config.json"

TEMPLATE=$(cat "$SCRIPT_DIR/desktop/claude_desktop_config.json")
RENDERED=$(render_template "$TEMPLATE")

if [ -f "$TARGET" ]; then
    echo "  기존 파일 발견 — mcpServers 항목만 병합합니다"
    python3 - <<EOF
import json

with open('$TARGET', 'r') as f:
    existing = json.load(f)

new_config = $RENDERED

if 'mcpServers' not in existing:
    existing['mcpServers'] = {}
existing['mcpServers']['spiral_buddy'] = new_config['mcpServers']['spiral_buddy']

with open('$TARGET', 'w') as f:
    json.dump(existing, f, indent=2, ensure_ascii=False)
print("  ✓ mcpServers.spiral_buddy 병합 완료")
EOF
else
    echo "$RENDERED" > "$TARGET"
    echo "  ✓ $TARGET 생성 완료"
fi

# --- 4. 프로젝트 .mcp.json (선택) ---
echo ""
echo "[4/4] Claude Code 프로젝트 설정 적용..."
read -p "  특정 프로젝트에 .mcp.json을 배포할까요? (y/N): " APPLY_PROJECT
if [ "$APPLY_PROJECT" = "y" ] || [ "$APPLY_PROJECT" = "Y" ]; then
    read -p "  프로젝트 경로 (예: /Users/yourname/Projects/my-project): " PROJECT_PATH
    CLAUDE_DIR="$PROJECT_PATH/.claude"
    mkdir -p "$CLAUDE_DIR/agents"

    MCP_TEMPLATE=$(cat "$SCRIPT_DIR/projects/iq-spiral-buddy/.mcp.json")
    render_template "$MCP_TEMPLATE" > "$CLAUDE_DIR/.mcp.json"

    cp "$SCRIPT_DIR/projects/iq-spiral-buddy/agents/spiral-buddy.md" "$CLAUDE_DIR/agents/spiral-buddy.md"
    cp "$SCRIPT_DIR/projects/iq-spiral-buddy/settings/settings.json" "$CLAUDE_DIR/settings.json"
    echo "  ✓ $CLAUDE_DIR/.mcp.json"
    echo "  ✓ $CLAUDE_DIR/agents/spiral-buddy.md"
    echo "  ✓ $CLAUDE_DIR/settings.json"
fi

# --- 완료 ---
echo ""
echo "=== 설치 완료 ==="
echo "Claude Desktop을 재시작하면 spiral_buddy MCP가 연결됩니다."
