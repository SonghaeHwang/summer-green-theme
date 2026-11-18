# summer-green-theme

여름 초록(Summer Green) 테마 모음입니다. PowerShell 7 프롬프트(oh-my-posh, Powerlevel10k 스타일), Windows Terminal, Claude Code, VS Code, Notepad++, Chrome, Slack 테마를 다른 PC에 그대로 적용합니다.

## 폴더 구성

| 폴더 | 내용 |
|---|---|
| `powershell\` | oh-my-posh 테마(`*.omp.json`), 프로필 테마 블록 |
| `windows-terminal\` | 색 구성표·창 테마 |
| `claude-code\` | 상태 표시줄, 테마 |
| `vscode\` | 테마 확장 프로그램 |
| `notepadpp\` | 테마 |
| `chrome\` | 테마 |
| `slack\` | 사이드바 테마 값 |

`install.cmd`와 `setup.ps1`은 저장소 맨 위에 있습니다.

## 사용법

1. 저장소를 받습니다. (비공개 저장소라 GitHub 로그인이 필요합니다)
   - Git이 있으면: `git clone https://github.com/SonghaeHwang/summer-green-theme.git`
   - Git이 없으면: 브라우저에서 GitHub에 로그인 → 저장소의 **Code → Download ZIP** → 압축 풀기
2. `summer-green-theme\install.cmd`를 더블클릭합니다.
   - PowerShell 7이 없으면 먼저 설치합니다. (관리자 권한 확인 창이 뜰 수 있음)
   - 이어서 `setup.ps1`이 나머지를 적용합니다.
3. 끝나면 Windows Terminal, VS Code, Claude Code를 모두 다시 엽니다.

PowerShell 7이 이미 있다면 `pwsh -ExecutionPolicy Bypass -File .\setup.ps1`로 바로 실행해도 됩니다.

## 적용 내용

| 항목 | 위치 |
|---|---|
| oh-my-posh + MesloLGM Nerd Font | winget / `oh-my-posh font install` |
| 테마 `powershell\summer.omp.json`(여름 초록, 기본), `p10k.omp.json`, `rainbow.omp.json` | `~\.config\ohmyposh\` |
| 테마 블록 `powershell\profile-theme.ps1` (oh-my-posh init, 자동 완성·`ls`·커서 색) | PowerShell 7 프로필 (`Documents\PowerShell\...profile.ps1`)의 `# >>> terminal-setup theme >>>` 표식 사이 |
| 색 구성표·창 테마 `Summer Green` (`windows-terminal\summer-green.json`) | Windows Terminal `settings.json`의 `schemes`, `themes`, `theme`, PowerShell 7 프로필 |
| 터미널 폰트 | Windows Terminal의 PowerShell 7 프로필, VS Code `terminal.integrated.fontFamily` |
| 상태 표시줄 `claude-code\statusline.js` (여름 초록 색) | `~\.claude\`, `~\.claude\settings.json`의 `statusLine` |
| Claude Code 테마 `claude-code\theme-summer-green.json` | `~\.claude\themes\summer-green.json`, `~\.claude\settings.json`의 `theme` = `custom:summer-green` |
| Notepad++ 테마 `notepadpp\summer-green.xml` (흰 배경, MesloLGM Nerd Font, 터미널 팔레트) | `%APPDATA%\Notepad++\themes\Summer Green.xml`, `config.xml`의 테마 지정 + 다크 모드 끔 |
| Slack 사이드바 테마 `slack\summer-green.txt` (**자동 적용 안 됨**) | Slack 환경설정 → 모양 → 사용자 지정 테마에 붙여넣기 (8개만 받으면 앞의 8개). 또는 DM에 붙여넣고 "사이드바 테마 전환" 클릭 |
| Windows 강조색 연초록 `#B7E4C7` + 제목 표시줄에 강조색 표시 | 레지스트리 `HKCU\...\DWM`, `HKCU\...\Explorer\Accent` (모든 창의 제목 표시줄에 적용) |
| Chrome 테마 `chrome\summer-green\manifest.json` (초록 창·탭, 주황 아이콘, 연한 하늘색 주소창) (**로드는 직접**) | `~\.config\chrome-theme\summer-green` → `chrome://extensions` → 개발자 모드 → **압축해제된 확장 프로그램을 로드합니다** |
| VS Code 테마 `vscode\summer-green-theme\` (흰 배경 라이트 테마, 포인트 주황·연한 하늘색) | `.vsix`로 묶어 `code --install-extension`으로 설치, VS Code `settings.json`의 `workbench.colorTheme` = `Summer Green` |

- 여러 번 실행해도 안전합니다. 이미 적용된 항목은 건너뜁니다.
- 수정하는 설정 파일은 같은 위치에 `.bak`으로 백업합니다.
- Node.js가 없으면 상태 표시줄 실행을 위해 설치합니다.
- Claude 설정에서는 `statusLine`과 `theme`만 바꿉니다. 훅(herdr 등) 같은 다른 설정은 옮기지 않습니다.
- Notepad++가 실행 중이면 테마 파일만 복사하고 `config.xml`은 건드리지 않습니다. (실행 중에 고치면 종료할 때 덮어씁니다) Notepad++를 닫고 다시 실행하세요.
- Windows 강조색을 바꾸기 전 값은 `%LOCALAPPDATA%\terminal-setup\accent-backup\*.reg`에 남습니다. 두 파일을 더블클릭하면 되돌아갑니다. 제목 표시줄 색이 바로 안 바뀌면 로그아웃 후 다시 로그인하세요.
- Chrome 테마는 폴더 복사까지만 자동입니다. Chrome 동기화는 웹 스토어 테마만 옮겨 주므로 PC마다 한 번 직접 로드해야 합니다. 되돌리려면 Chrome 설정 → 모양 → **기본값으로 재설정**.

## 이 PC에서 설정을 바꾼 뒤 갱신하기

테마나 상태 표시줄을 수정했다면 해당 앱 폴더에 다시 복사하고 GitHub에 올리세요.
프로필의 색 설정이나 Windows Terminal 색 구성표를 바꿨다면 `powershell\profile-theme.ps1`, `windows-terminal\summer-green.json`도 직접 고쳐 주세요.
프로필에 이미 `oh-my-posh init` 줄이 있는 PC에서는 프로필을 건드리지 않습니다. 여름 테마로 바꾸려면 그 줄을 지우고 다시 실행하세요.

```powershell
Copy-Item "$HOME\.config\ohmyposh\*.omp.json" "$HOME\hs\summer-green-theme\powershell\" -Force
Copy-Item "$HOME\.claude\statusline.js" "$HOME\hs\summer-green-theme\claude-code\" -Force
Copy-Item "$HOME\.claude\themes\summer-green.json" "$HOME\hs\summer-green-theme\claude-code\theme-summer-green.json" -Force
Copy-Item "$env:APPDATA\Notepad++\themes\Summer Green.xml" "$HOME\hs\summer-green-theme\notepadpp\summer-green.xml" -Force
Copy-Item "$HOME\.config\chrome-theme\summer-green\manifest.json" "$HOME\hs\summer-green-theme\chrome\summer-green\" -Force
# VS Code 테마: 설치된 최신 버전 폴더에서 색 파일만 복사 (색을 바꿨다면 package.json 의 version 도 올려야 다른 PC에서 다시 설치됨)
$vsExt = Get-ChildItem "$HOME\.vscode\extensions\local.summer-green-theme-*" | Sort-Object { [version]($_.Name -replace '.*-') } | Select-Object -Last 1
Copy-Item "$vsExt\themes\summer-green-color-theme.json" "$HOME\hs\summer-green-theme\vscode\summer-green-theme\themes\" -Force
git -C "$HOME\hs\summer-green-theme" commit -am "테마 설정 갱신"
git -C "$HOME\hs\summer-green-theme" push
```
