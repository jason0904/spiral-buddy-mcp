# claude-configs

Claude Code / Claude Desktop 설정 파일 모음.  
새 PC에서 `git clone` 후 설치 스크립트 한 번으로 세팅 완료.

## 구조

```
claude-configs/
├── global/
│   ├── agents/spiral-buddy.md       # 전역 에이전트 (~/.claude/agents/)
│   └── skills/spiral-buddy.md       # 전역 스킬 (~/.claude/skills/)
├── desktop/
│   └── claude_desktop_config.json   # Desktop MCP 설정 템플릿
├── projects/
│   └── iq-spiral-buddy/
│       ├── agents/spiral-buddy.md   # 프로젝트 에이전트
│       ├── .mcp.json                # 프로젝트 MCP 설정
│       └── settings/settings.json  # 훅 설정
├── install.ps1                      # Windows 설치 스크립트
└── install.sh                       # macOS 설치 스크립트
```

## 전제 조건

| 항목 | Windows | macOS |
|---|---|---|
| Node.js | [nodejs.org](https://nodejs.org) | `brew install node` |
| Git | [git-scm.com](https://git-scm.com) | `brew install git` |
| iq-spiral-buddy 레포 | 로컬에 clone 되어 있어야 함 | 동일 |
| Obsidian | Vault 경로 알고 있어야 함 | 동일 |

> **API Key 불필요** — Claude Desktop OAuth 토큰을 사용하므로 `ANTHROPIC_API_KEY` 없어도 됩니다.

---

## Windows 설치

### 1. 레포 clone

```powershell
git clone <repo-url>
cd claude-configs
```

### 2. 설치 스크립트 실행

PowerShell을 **관리자 권한**으로 열고 실행 (junction 생성에 필요):

```powershell
.\install.ps1
```

아래 항목을 입력하라는 프롬프트가 뜹니다:

| 항목 | 예시 |
|---|---|
| iq-spiral-buddy 레포 경로 | `C:\Projects\iq-spiral-buddy` |
| Obsidian Vault 경로 | `C:\Users\YourName\Documents\Obsidian Vault` |
| Vault 이름 | `Obsidian Vault` |

### 3. 설치 결과

| 생성되는 것 | 위치 |
|---|---|
| 전역 에이전트 | `~\.claude\agents\spiral-buddy.md` |
| 전역 스킬 | `~\.claude\skills\spiral-buddy.md` |
| MCP 심링크 | `C:\mcp-spiral` → iq-spiral-buddy 레포 |
| Desktop MCP 설정 | `%APPDATA%\Claude\claude_desktop_config.json` |

### 4. Claude Desktop 재시작

설치 후 Claude Desktop을 재시작하면 `spiral_buddy` MCP가 연결됩니다.

---

## macOS 설치

### 1. 레포 clone

```bash
git clone <repo-url>
cd claude-configs
```

### 2. 설치 스크립트 실행

```bash
bash install.sh
```

아래 항목을 입력하라는 프롬프트가 뜹니다:

| 항목 | 예시 |
|---|---|
| iq-spiral-buddy 레포 경로 | `/Users/yourname/Projects/iq-spiral-buddy` |
| Obsidian Vault 경로 | `/Users/yourname/Documents/Obsidian Vault` |
| Vault 이름 | `Obsidian Vault` |

> 심링크 생성 시 `sudo` 권한을 요청합니다.

### 3. 설치 결과

| 생성되는 것 | 위치 |
|---|---|
| 전역 에이전트 | `~/.claude/agents/spiral-buddy.md` |
| 전역 스킬 | `~/.claude/skills/spiral-buddy.md` |
| MCP 심링크 | `/usr/local/mcp-spiral` → iq-spiral-buddy 레포 |
| Desktop MCP 설정 | `~/Library/Application Support/Claude/claude_desktop_config.json` |

### 4. Claude Desktop 재시작

설치 후 Claude Desktop을 재시작하면 `spiral_buddy` MCP가 연결됩니다.

---

## 프로젝트별 설정 적용

`projects/` 디렉토리 아래 프로젝트별 `.claude/` 설정이 있습니다.  
해당 레포에 수동으로 복사해서 사용하세요.

**예시 — iq-spiral-buddy:**

```bash
# macOS / Git Bash
cp projects/iq-spiral-buddy/agents/spiral-buddy.md  <레포경로>/.claude/agents/
cp projects/iq-spiral-buddy/.mcp.json               <레포경로>/.claude/.mcp.json
cp projects/iq-spiral-buddy/settings/settings.json  <레포경로>/.claude/settings.json
```

```powershell
# Windows
Copy-Item projects\iq-spiral-buddy\agents\spiral-buddy.md  <레포경로>\.claude\agents\
Copy-Item projects\iq-spiral-buddy\.mcp.json               <레포경로>\.claude\.mcp.json
Copy-Item projects\iq-spiral-buddy\settings\settings.json  <레포경로>\.claude\settings.json
```

---

## 설정 변경 후 업데이트

에이전트 프롬프트나 설정을 수정했을 때 레포에 반영하는 방법:

```bash
# 변경된 파일을 레포로 복사 후 커밋
git add -A
git commit -m "update: spiral-buddy 프롬프트 수정"
git push
```
