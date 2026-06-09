#!/bin/bash
# Claude Configs — macOS 설치 스크립트
# 새 PC에서: git clone 후 bash install.sh 실행
# 전제: Node.js, git 설치되어 있어야 함 (brew install node 권장)

set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

echo ""
echo "=== Claude Configs 설치 (macOS) ==="

# --- 입력값 수집 ---
read -p "iq-spiral-buddy 레포 경로 (예: /Users/yourname/Projects/iq-spiral-buddy): " SPIRAL_REPO_PATH
read -p "Obsidian Vault 경로 (예: /Users/yourname/Documents/Obsidian Vault): " VAULT_PATH
read -p "Vault 이름 (예: Obsidian Vault): " VAULT_NAME

# Node 경로 자동 감지 (Apple Silicon: /opt/homebrew, Intel: /usr/local)
NODE_PATH=$(which node 2>/dev/null || echo "")
if [ -z "$NODE_PATH" ]; then
    echo "❌ Node.js를 찾을 수 없습니다. brew install node 후 다시 실행하세요."
    exit 1
fi
echo "  Node.js 감지: $NODE_PATH"

# --- 1. 글로벌 에이전트 ---
echo ""
echo "[1/4] 글로벌 에이전트 설치..."
mkdir -p "$HOME/.claude/agents"
cp "$SCRIPT_DIR/global/agents/spiral-buddy.md" "$HOME/.claude/agents/spiral-buddy.md"
echo "  ✓ ~/.claude/agents/spiral-buddy.md"

# --- 2. 글로벌 스킬 ---
echo ""
echo "[2/4] 글로벌 스킬 설치..."
mkdir -p "$HOME/.claude/skills"
cp "$SCRIPT_DIR/global/skills/spiral-buddy.md" "$HOME/.claude/skills/spiral-buddy.md"
echo "  ✓ ~/.claude/skills/spiral-buddy.md"

# --- 3. /usr/local/mcp-spiral 심링크 생성 ---
echo ""
echo "[3/4] /usr/local/mcp-spiral 심링크 생성..."
MCP_LINK="/usr/local/mcp-spiral"
if [ -L "$MCP_LINK" ] || [ -e "$MCP_LINK" ]; then
    echo "  이미 존재함, 건너뜀 ($MCP_LINK)"
else
    sudo ln -s "$SPIRAL_REPO_PATH" "$MCP_LINK"
    echo "  ✓ $MCP_LINK -> $SPIRAL_REPO_PATH"
fi

# tsx 경로 확인
TSX_PATH="$MCP_LINK/node_modules/tsx/dist/cli.mjs"
if [ ! -f "$TSX_PATH" ]; then
    echo "  ⚠ tsx를 찾을 수 없음. iq-spiral-buddy에서 pnpm install 먼저 실행하세요."
fi

# --- 4. Claude Desktop config ---
echo ""
echo "[4/4] Claude Desktop 설정 적용..."
DESKTOP_CONFIG_DIR="$HOME/Library/Application Support/Claude"
mkdir -p "$DESKTOP_CONFIG_DIR"
TARGET="$DESKTOP_CONFIG_DIR/claude_desktop_config.json"

# 플레이스홀더 치환
VAULT_PATH_ESCAPED="${VAULT_PATH//\//\\/}"
NEW_MCP_BLOCK=$(cat "$SCRIPT_DIR/desktop/claude_desktop_config.json" \
    | sed "s|%%VAULT_PATH%%|$VAULT_PATH|g" \
    | sed "s|%%VAULT_NAME%%|$VAULT_NAME|g" \
    | sed "s|C:\\\\\\\\Program Files\\\\\\\\nodejs\\\\\\\\node.exe|$NODE_PATH|g" \
    | sed "s|C:\\\\\\\\mcp-spiral|$MCP_LINK|g" \
    | sed 's|\\\\|/|g')

if [ -f "$TARGET" ]; then
    echo "  기존 claude_desktop_config.json 발견 — mcpServers 항목만 병합합니다"
    # Python으로 JSON 병합 (macOS 기본 탑재)
    python3 - <<EOF
import json, sys

with open('$TARGET', 'r') as f:
    existing = json.load(f)

new_config = $NEW_MCP_BLOCK

if 'mcpServers' not in existing:
    existing['mcpServers'] = {}

existing['mcpServers']['spiral_buddy'] = new_config['mcpServers']['spiral_buddy']

with open('$TARGET', 'w') as f:
    json.dump(existing, f, indent=2, ensure_ascii=False)

print("  ✓ mcpServers.spiral_buddy 병합 완료")
EOF
else
    echo "$NEW_MCP_BLOCK" > "$TARGET"
    echo "  ✓ $TARGET 생성 완료"
fi

# --- 완료 ---
echo ""
echo "=== 설치 완료 ==="
echo "Claude Desktop을 재시작하면 spiral_buddy MCP가 연결됩니다."
echo ""
echo "프로젝트별 설정은 projects/ 디렉토리를 참고하세요."
echo "  예) iq-spiral-buddy: projects/iq-spiral-buddy/ 의 파일을 해당 레포 .claude/ 에 복사"
