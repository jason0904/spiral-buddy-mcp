# spiral-buddy-mcp

Claude Code / Claude Desktop 설정 파일 + MCP 소스 모음.  
`git clone` 후 설치 스크립트 한 번으로 세팅 완료.

## 구조

```
spiral-buddy-mcp/
├── mcp/
│   ├── src/          # MCP 서버 소스 (TypeScript)
│   ├── package.json
│   └── tsconfig.json
├── global/
│   ├── agents/spiral-buddy.md       # 전역 에이전트 (~/.claude/agents/)
│   └── skills/spiral-buddy.md       # 전역 스킬 (~/.claude/skills/)
├── desktop/
│   └── claude_desktop_config.json   # Desktop MCP 설정 템플릿
├── projects/
│   └── iq-spiral-buddy/
│       ├── agents/spiral-buddy.md
│       ├── .mcp.json
│       └── settings/settings.json
├── config.example.json              # 사용자 설정 템플릿
├── install.ps1                      # Windows 설치 스크립트
└── install.sh                       # macOS 설치 스크립트
```

## 전제 조건

| 항목 | Windows | macOS |
|---|---|---|
| Node.js | [nodejs.org](https://nodejs.org) | `brew install node` |
| Git | [git-scm.com](https://git-scm.com) | `brew install git` |
| Obsidian | Vault 경로 알고 있어야 함 | 동일 |

> **iq-spiral-buddy 레포 별도 clone 불필요** — MCP 소스가 이 레포 `mcp/` 안에 포함되어 있습니다.

> **API Key 불필요** — Claude Desktop OAuth 토큰을 사용하므로 `ANTHROPIC_API_KEY` 없어도 됩니다.

---

## Windows 설치

### 1. 레포 clone

```powershell
git clone https://github.com/jason0904/spiral-buddy-mcp.git
cd spiral-buddy-mcp
```

### 2. 설치 스크립트 실행

```powershell
.\install.ps1
```

아래 항목을 입력하라는 프롬프트가 뜹니다:

| 항목 | 예시 |
|---|---|
| Obsidian Vault 경로 | `C:\Users\YourName\Documents\Obsidian Vault` |
| Vault 이름 | `Obsidian Vault` |

입력한 값은 `config.json`에 저장되어 **다음 실행 시 재입력 불필요**합니다.

### 3. 설치 결과

| 생성되는 것 | 위치 |
|---|---|
| MCP 의존성 | `mcp/node_modules/` (npm install 자동 실행) |
| 전역 에이전트 | `~\.claude\agents\spiral-buddy.md` |
| 전역 스킬 | `~\.claude\skills\spiral-buddy.md` |
| Desktop MCP 설정 | `%APPDATA%\Claude\claude_desktop_config.json` |

### 4. Claude Desktop 재시작

설치 후 Claude Desktop을 재시작하면 `spiral_buddy` MCP가 연결됩니다.

---

## macOS 설치

### 1. 레포 clone

```bash
git clone https://github.com/jason0904/spiral-buddy-mcp.git
cd spiral-buddy-mcp
```

### 2. 설치 스크립트 실행

```bash
bash install.sh
```

아래 항목을 입력하라는 프롬프트가 뜹니다:

| 항목 | 예시 |
|---|---|
| Obsidian Vault 경로 | `/Users/yourname/Documents/Obsidian Vault` |
| Vault 이름 | `Obsidian Vault` |

### 3. 설치 결과

| 생성되는 것 | 위치 |
|---|---|
| MCP 의존성 | `mcp/node_modules/` (npm install 자동 실행) |
| 전역 에이전트 | `~/.claude/agents/spiral-buddy.md` |
| 전역 스킬 | `~/.claude/skills/spiral-buddy.md` |
| Desktop MCP 설정 | `~/Library/Application Support/Claude/claude_desktop_config.json` |

### 4. Claude Desktop 재시작

설치 후 Claude Desktop을 재시작하면 `spiral_buddy` MCP가 연결됩니다.

---

## 프로젝트별 설정 적용

설치 스크립트 실행 중 Step 4에서 특정 프로젝트에 `.mcp.json`을 배포할 수 있습니다.  
프로젝트 경로를 입력하면 아래 파일이 자동으로 복사됩니다:

| 파일 | 위치 |
|---|---|
| `.mcp.json` | `<프로젝트>/.claude/.mcp.json` |
| `agents/spiral-buddy.md` | `<프로젝트>/.claude/agents/` |
| `settings.json` | `<프로젝트>/.claude/settings.json` |

---

## 설정 변경 후 업데이트

```bash
git pull
bash install.sh   # 또는 .\install.ps1
```

`config.json`이 있으면 저장된 값으로 자동 적용됩니다.
