#Requires -Version 7
# ============================================================
#  터미널 + Claude Code 커스텀 설정 한 번에 적용
#   1. oh-my-posh 설치 + Meslo Nerd Font 설치
#   2. 테마(summer / p10k / rainbow .omp.json) → ~\.config\ohmyposh
#   3. PowerShell 7 프로필에 테마 블록(powershell\profile-theme.ps1) 추가
#   4. Windows Terminal의 PowerShell 7 프로필 폰트 + Summer Green 색 구성표/테마 지정
#   5. VS Code 터미널 폰트 지정
#   6. Claude Code 상태 표시줄(statusline.js) 설치 + settings.json 등록
#   7. Claude Code 테마(Summer Green) → ~\.claude\themes + settings.json 의 theme 지정
#   8. Notepad++ 테마(Summer Green) → %APPDATA%\Notepad++\themes + config.xml (다크 모드 끔)
#   9. Windows 강조색 연초록 + 제목 표시줄에 강조색 표시 (모든 창에 적용됨)
#  10. Chrome 테마(Summer Green) → ~\.config\chrome-theme\summer-green (Chrome 에서 로드는 직접)
#  11. VS Code 테마(Summer Green) 확장 프로그램 설치 + settings.json 의 colorTheme 지정
#
#  실행 (PowerShell 7에서):
#    pwsh -ExecutionPolicy Bypass -File .\setup.ps1
#  여러 번 실행해도 안전합니다. 이미 적용된 항목은 건너뜁니다.
#  수정하는 설정 파일은 같은 폴더에 .bak 으로 백업합니다.
# ============================================================

$ErrorActionPreference = 'Stop'
$Src  = $PSScriptRoot
$Font = 'MesloLGM Nerd Font'

function Step($m) { Write-Host "`n▶ $m" -ForegroundColor Cyan }
function Ok($m)   { Write-Host "  ✔ $m" -ForegroundColor Green }
function Skip($m) { Write-Host "  · $m" -ForegroundColor DarkGray }
function Warn($m) { Write-Host "  ⚠ $m" -ForegroundColor Yellow }

function Backup($path) { if (Test-Path $path) { Copy-Item $path "$path.bak" -Force } }
function Read-Json($path) { Get-Content $path -Raw -Encoding utf8 | ConvertFrom-Json -AsHashtable }
function Save-Json($path, $obj) { Backup $path; $obj | ConvertTo-Json -Depth 50 | Set-Content $path -Encoding utf8 }

function Find-Posh {
    $c = Get-Command oh-my-posh -ErrorAction SilentlyContinue
    if ($c) { return $c.Source }
    foreach ($p in "$env:LOCALAPPDATA\Microsoft\WindowsApps\oh-my-posh.exe",
                   "$env:LOCALAPPDATA\Programs\oh-my-posh\bin\oh-my-posh.exe") {
        if (Test-Path $p) { return $p }
    }
}

# ── 1. oh-my-posh + 폰트 ─────────────────────────────────────
Step 'oh-my-posh 설치'
$posh = Find-Posh
if ($posh) { Skip "이미 설치됨 ($(& $posh version))" }
else {
    winget install JanDeDobbeleer.OhMyPosh --source winget --scope user `
        --accept-package-agreements --accept-source-agreements --disable-interactivity
    $posh = Find-Posh
    if (-not $posh) { throw 'oh-my-posh 설치 후 실행 파일을 찾지 못했습니다. 새 터미널에서 다시 실행해 주세요.' }
    Ok "설치 완료 ($(& $posh version))"
}

Step "폰트 설치 ($Font)"
$fontDirs = "$env:LOCALAPPDATA\Microsoft\Windows\Fonts", "$env:WINDIR\Fonts"
if (Get-ChildItem $fontDirs -Filter 'MesloLGM*Nerd*' -ErrorAction SilentlyContinue) { Skip '이미 설치됨' }
else { & $posh font install meslo; Ok '설치 완료' }

# ── 2. 테마 파일 ─────────────────────────────────────────────
Step '테마 파일 복사'
$themeDir = Join-Path $HOME '.config\ohmyposh'
New-Item -ItemType Directory -Force $themeDir | Out-Null
Copy-Item "$Src\powershell\*.omp.json" $themeDir -Force
Ok $themeDir

# ── 3. PowerShell 7 프로필 ───────────────────────────────────
Step 'PowerShell 7 프로필'
$prof = $PROFILE.CurrentUserCurrentHost
New-Item -ItemType Directory -Force (Split-Path $prof) | Out-Null
if (-not (Test-Path $prof)) { New-Item -ItemType File $prof | Out-Null }
#   테마 블록은 표식 주석 사이에 넣는다. 다시 실행하면 그 사이만 최신 내용으로 바꾼다.
$begin = '# >>> terminal-setup theme >>>'
$end   = '# <<< terminal-setup theme <<<'
$block = "$begin`r`n" + (Get-Content "$Src\powershell\profile-theme.ps1" -Raw -Encoding utf8).TrimEnd() + "`r`n$end"
$cur   = [string](Get-Content $prof -Raw -Encoding utf8)
$marked = [regex]::Escape($begin) + '[\s\S]*?' + [regex]::Escape($end)
if ($cur -match $marked) {
    $new = [regex]::Replace($cur, $marked, { $block })
    if ($new -eq $cur) { Skip "이미 적용됨 ($prof)" }
    else { Backup $prof; Set-Content $prof $new -Encoding utf8 -NoNewline; Ok "테마 블록을 갱신함 ($prof)" }
}
elseif ($cur -match 'oh-my-posh init') {
    Skip "프로필에 oh-my-posh init 줄이 이미 있어 그대로 둠 ($prof)"
    Skip '여름 테마로 바꾸려면 기존 oh-my-posh 관련 줄을 지우고 이 스크립트를 다시 실행하세요.'
}
else {
    Backup $prof
    Add-Content $prof -Encoding utf8 "`r`n$block"
    Ok "추가함 ($prof)"
}

# ── 4. Windows Terminal 폰트 + 색 구성표 (PowerShell 7 프로필만) ─
Step 'Windows Terminal 폰트 / Summer Green 테마'
$summer = Read-Json "$Src\windows-terminal\summer-green.json"
$wtFiles = Get-ChildItem "$env:LOCALAPPDATA\Packages\Microsoft.WindowsTerminal*\LocalState\settings.json" -ErrorAction SilentlyContinue
if (-not $wtFiles) { Warn 'Windows Terminal 설정 파일이 없습니다. Windows Terminal을 한 번 실행한 뒤 이 스크립트를 다시 실행하세요.' }
foreach ($f in $wtFiles) {
    try {
        $wt = Read-Json $f.FullName
        $targets = @($wt.profiles.list | Where-Object { $_.source -eq 'Windows.Terminal.PowershellCore' -or $_.commandline -match 'pwsh' })
        $changed = $false
        # 색 구성표 / 창 테마: 같은 이름이 있으면 바꾸고, 없으면 추가
        foreach ($pair in @(@('schemes', $summer.scheme), @('themes', $summer.theme))) {
            $key, $item = $pair
            $have = @($wt[$key] | Where-Object { $_ -and $_.name -eq $item.name })
            if ($have.Count -ne 1 -or ($have[0] | ConvertTo-Json -Depth 10) -ne ($item | ConvertTo-Json -Depth 10)) {
                $wt[$key] = @(@($wt[$key] | Where-Object { $_ -and $_.name -ne $item.name }) + $item); $changed = $true
            }
        }
        if ($wt.theme -ne $summer.theme.name) { $wt.theme = $summer.theme.name; $changed = $true }
        if (-not $targets) {
            # PowerShell 7을 막 설치해 Windows Terminal이 아직 프로필을 만들지 않은 경우: 자동 생성 프로필 항목을 미리 추가
            $p = [ordered]@{ guid = '{574e775e-4f2a-5b96-ac1e-a2962a402336}'; source = 'Windows.Terminal.PowershellCore'; name = 'PowerShell'; hidden = $false; font = @{ face = $Font } }
            foreach ($k in $summer.profile.Keys) { $p[$k] = $summer.profile[$k] }
            $wt.profiles.list = @($wt.profiles.list) + $p
            $wt.defaultProfile = $p.guid
            Save-Json $f.FullName $wt; Ok "PowerShell 7 프로필을 추가하고 기본 프로필로 지정함 ($($f.FullName))"; continue
        }
        foreach ($p in $targets) {
            if ($p.font.face -ne $Font) {
                if (-not $p.font) { $p.font = @{} }
                $p.font.face = $Font; $changed = $true
            }
            foreach ($k in $summer.profile.Keys) {
                if ($p[$k] -ne $summer.profile[$k]) { $p[$k] = $summer.profile[$k]; $changed = $true }
            }
        }
        if ($changed) { Save-Json $f.FullName $wt; Ok "적용함 ($($f.FullName))" } else { Skip '이미 적용됨' }
    } catch { Warn "자동 수정 실패: $($_.Exception.Message) → PowerShell 프로필의 글꼴을 '$Font'로 직접 바꿔 주세요." }
}

# ── 5. VS Code 터미널 폰트 ───────────────────────────────────
Step 'VS Code 터미널 폰트'
$vs = "$env:APPDATA\Code\User\settings.json"
if (-not (Test-Path (Split-Path $vs))) { Skip 'VS Code가 설치되어 있지 않아 건너뜀' }
else {
    try {
        $j = if (Test-Path $vs) { Read-Json $vs } else { @{} }
        if ($j['terminal.integrated.fontFamily'] -eq $Font) { Skip '이미 적용됨' }
        else { $j['terminal.integrated.fontFamily'] = $Font; Save-Json $vs $j; Ok '적용함' }
    } catch { Warn "자동 수정 실패: $($_.Exception.Message) → settings.json에 `"terminal.integrated.fontFamily`": `"$Font`" 를 직접 넣어 주세요." }
}

# ── 6. Claude Code 상태 표시줄 ───────────────────────────────
Step 'Claude Code 상태 표시줄'
if (-not (Get-Command node -ErrorAction SilentlyContinue)) {
    Warn 'Node.js가 없어 설치합니다 (상태 표시줄 실행에 필요)'
    winget install OpenJS.NodeJS.LTS --source winget --accept-package-agreements --accept-source-agreements --disable-interactivity
}
$claudeDir = Join-Path $HOME '.claude'
New-Item -ItemType Directory -Force $claudeDir | Out-Null
$sl = Join-Path $claudeDir 'statusline.js'
Backup $sl
Copy-Item "$Src\claude-code\statusline.js" $sl -Force
Ok "복사함 ($sl)"

$cs  = Join-Path $claudeDir 'settings.json'
$cmd = 'node "' + ($sl -replace '\\', '/') + '"'
try {
    $j = if (Test-Path $cs) { Read-Json $cs } else { @{} }
    if ($j.statusLine.command -eq $cmd) { Skip 'settings.json 이미 적용됨' }
    else {
        $j['statusLine'] = [ordered]@{ type = 'command'; command = $cmd; padding = 0 }
        Save-Json $cs $j; Ok "settings.json에 등록함 ($cs)"
    }
} catch { Warn "자동 수정 실패: $($_.Exception.Message)" }

# ── 7. Claude Code 테마 (Summer Green) ──────────────────────
Step 'Claude Code 테마 (Summer Green)'
$themesDir = Join-Path $claudeDir 'themes'
New-Item -ItemType Directory -Force $themesDir | Out-Null
Copy-Item "$Src\claude-code\theme-summer-green.json" (Join-Path $themesDir 'summer-green.json') -Force
Ok "복사함 ($themesDir\summer-green.json)"
try {
    $j = if (Test-Path $cs) { Read-Json $cs } else { @{} }
    if ($j['theme'] -eq 'custom:summer-green') { Skip 'settings.json 이미 적용됨' }
    else { $j['theme'] = 'custom:summer-green'; Save-Json $cs $j; Ok "settings.json에 테마 지정함 ($cs)" }
} catch { Warn "자동 수정 실패: $($_.Exception.Message) → Claude Code에서 /theme 로 Summer Green 을 고르세요." }

# ── 8. Notepad++ 테마 (Summer Green) ────────────────────────
Step 'Notepad++ 테마 (Summer Green)'
$nppDir = Join-Path $env:APPDATA 'Notepad++'
$nppCfg = Join-Path $nppDir 'config.xml'
if (-not (Test-Path $nppDir)) { Skip 'Notepad++ 설정 폴더가 없어 건너뜀 (설치 후 한 번 실행하고 다시 실행하세요)' }
else {
    $nppTheme = Join-Path $nppDir 'themes\Summer Green.xml'
    New-Item -ItemType Directory -Force (Split-Path $nppTheme) | Out-Null
    Copy-Item "$Src\notepadpp\summer-green.xml" $nppTheme -Force
    Ok "복사함 ($nppTheme)"
    if (Get-Process notepad++ -ErrorAction SilentlyContinue) {
        # 실행 중에 config.xml 을 고치면 Notepad++ 가 종료하면서 덮어쓴다
        Warn 'Notepad++ 가 실행 중이라 config.xml 은 건드리지 않음 → 닫고 다시 실행하거나, 설정 → 스타일 설정에서 Summer Green 을 고르세요.'
    }
    elseif (-not (Test-Path $nppCfg)) { Warn 'config.xml 이 없습니다. Notepad++ 를 한 번 실행한 뒤 다시 실행하세요.' }
    else {
        try {
            $raw = [IO.File]::ReadAllText($nppCfg)
            $new = $raw
            $dm = [regex]::Match($new, '<GUIConfig name="DarkMode"[^>]*>')
            if ($dm.Success) {
                $v = $dm.Value -replace ' enable="yes"', ' enable="no"' -replace ' lightThemeName="[^"]*"', ' lightThemeName="Summer Green.xml"'
                $new = $new.Replace($dm.Value, $v)
            }
            $line = '<GUIConfig name="stylerTheme" path="' + $nppTheme + '" />'
            if ($new -match '<GUIConfig name="stylerTheme"[^>]*>') {
                $new = [regex]::Replace($new, '<GUIConfig name="stylerTheme"[^>]*>', { $line })
            } else {
                $m = [regex]::Match($new, '(\r?\n)([ \t]*)</GUIConfigs>')
                $new = $new.Insert($m.Index, $m.Groups[1].Value + $m.Groups[2].Value + '    ' + $line)
            }
            [xml]$new | Out-Null   # 깨진 XML 이면 여기서 예외
            if ($new -eq $raw) { Skip 'config.xml 이미 적용됨' }
            else { Backup $nppCfg; [IO.File]::WriteAllText($nppCfg, $new, (New-Object System.Text.UTF8Encoding($false))); Ok "config.xml 에 테마 지정, 다크 모드 끔 ($nppCfg)" }
        } catch { Warn "자동 수정 실패: $($_.Exception.Message) → 설정 → 스타일 설정에서 Summer Green 을 고르세요." }
    }
}

# ── 9. Windows 강조색 (제목 표시줄 연초록) ───────────────────
Step 'Windows 강조색 연초록 (제목 표시줄)'
#   Notepad++ 등 창 맨 위 제목 표시줄은 Windows 가 그리므로 강조색으로 바꾼다. 모든 창에 적용된다.
#   바꾸기 전 값은 %LOCALAPPDATA%\terminal-setup\accent-backup 에 .reg 로 남긴다 (더블클릭하면 복원).
$dwm = 'HKCU:\Software\Microsoft\Windows\DWM'
$acc = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\Accent'
$cur = Get-ItemProperty $dwm -ErrorAction SilentlyContinue
if ($cur -and ('{0:X8}' -f $cur.AccentColor) -eq 'FFC7E4B7' -and $cur.ColorPrevalence -eq 1) { Skip '이미 적용됨' }
else {
    $bk = Join-Path $env:LOCALAPPDATA 'terminal-setup\accent-backup'
    if (-not (Test-Path $bk)) {
        New-Item -ItemType Directory -Force $bk | Out-Null
        reg export 'HKCU\Software\Microsoft\Windows\DWM' "$bk\dwm.reg" /y | Out-Null
        reg export 'HKCU\Software\Microsoft\Windows\CurrentVersion\Explorer\Accent' "$bk\accent.reg" /y 2>$null | Out-Null
    }
    #   팔레트: 밝은 3단계, 강조색 #B7E4C7, 어두운 3단계, 보조색
    $pal = [byte[]]@()
    foreach ($h in 'E8F7EC','D8F3DC','C8EFD4','B7E4C7','8FCFA5','2BA85F','1E8E4E','F7630C') {
        $pal += [Convert]::ToByte($h.Substring(0,2),16), [Convert]::ToByte($h.Substring(2,2),16), [Convert]::ToByte($h.Substring(4,2),16), 0
    }
    if (-not (Test-Path $acc)) { New-Item $acc -Force | Out-Null }
    New-ItemProperty $acc -Name AccentPalette   -Value $pal -PropertyType Binary -Force | Out-Null
    New-ItemProperty $acc -Name AccentColorMenu -Value 0xFFC7E4B7 -PropertyType DWord -Force | Out-Null   # ABGR
    New-ItemProperty $acc -Name StartColorMenu  -Value 0xFF5FA82B -PropertyType DWord -Force | Out-Null
    New-ItemProperty $dwm -Name AccentColor           -Value 0xFFC7E4B7 -PropertyType DWord -Force | Out-Null
    New-ItemProperty $dwm -Name ColorizationColor     -Value 0xC4B7E4C7 -PropertyType DWord -Force | Out-Null   # ARGB
    New-ItemProperty $dwm -Name ColorizationAfterglow -Value 0xC4B7E4C7 -PropertyType DWord -Force | Out-Null
    New-ItemProperty $dwm -Name ColorPrevalence       -Value 1 -PropertyType DWord -Force | Out-Null
    New-ItemProperty 'HKCU:\Control Panel\Desktop' -Name AutoColorization -Value 0 -PropertyType DWord -Force | Out-Null   # 배경 화면 따라가기 끔
    Add-Type -Namespace TS -Name U -MemberDefinition '[DllImport("user32.dll",CharSet=CharSet.Unicode)] public static extern IntPtr SendMessageTimeout(IntPtr h,uint m,UIntPtr w,string l,uint f,uint t,out UIntPtr r);' -ErrorAction SilentlyContinue
    $r = [UIntPtr]::Zero
    foreach ($s in 'ImmersiveColorSet', 'WindowsThemeElement') { [void][TS.U]::SendMessageTimeout([IntPtr]0xffff, 0x1A, [UIntPtr]::Zero, $s, 2, 3000, [ref]$r) }
    Ok "적용함 (이전 값 백업: $bk)"
    Skip '제목 표시줄 색이 바로 안 바뀌면 로그아웃 후 다시 로그인하세요.'
}

# ── 10. Chrome 테마 (Summer Green) ──────────────────────────
Step 'Chrome 테마 (Summer Green)'
#   Chrome 137+ 는 명령줄(--load-extension)로 확장 프로그램을 불러올 수 없어서 폴더만 복사한다.
$chromeTheme = Join-Path $HOME '.config\chrome-theme\summer-green'
New-Item -ItemType Directory -Force $chromeTheme | Out-Null
Copy-Item "$Src\chrome\summer-green\*" $chromeTheme -Force
Ok "복사함 ($chromeTheme)"
Warn "Chrome 에서 직접 로드: chrome://extensions → 오른쪽 위 '개발자 모드' 켜기 → '압축해제된 확장 프로그램을 로드합니다' → 위 폴더 선택 (이미 로드했다면 ↻ 새로고침)"

# ── 11. VS Code 테마 (Summer Green) ─────────────────────────
Step 'VS Code 테마 (Summer Green)'
#   vscode\summer-green-theme 를 .vsix 로 묶어 code --install-extension 으로 설치하고 colorTheme 을 지정한다.
$code = (Get-Command code -ErrorAction SilentlyContinue).Source
if (-not $code) { $code = "$env:LOCALAPPDATA\Programs\Microsoft VS Code\bin\code.cmd"; if (-not (Test-Path $code)) { $code = $null } }
if (-not $code) { Skip 'VS Code(code 명령)가 없어 건너뜀' }
else {
    $extSrc = Join-Path $Src 'vscode\summer-green-theme'
    $ver = (Get-Content "$extSrc\package.json" -Raw | ConvertFrom-Json).version
    $installed = & $code --list-extensions --show-versions 2>$null
    if ($installed -contains "local.summer-green-theme@$ver") { Skip "확장 프로그램 $ver 이미 설치됨" }
    else {
        Add-Type -AssemblyName System.IO.Compression, System.IO.Compression.FileSystem
        $vsix = Join-Path $env:TEMP "summer-green-theme-$ver.vsix"
        if (Test-Path $vsix) { Remove-Item $vsix -Force }
        $zip = [IO.Compression.ZipFile]::Open($vsix, 'Create')
        try {
            $ct = '<?xml version="1.0" encoding="utf-8"?><Types xmlns="http://schemas.openxmlformats.org/package/2006/content-types"><Default Extension=".json" ContentType="application/json"/><Default Extension=".vsixmanifest" ContentType="text/xml"/><Default Extension="" ContentType="text/plain"/></Types>'
            $w = New-Object IO.StreamWriter($zip.CreateEntry('[Content_Types].xml').Open()); $w.Write($ct); $w.Close()
            [void][IO.Compression.ZipFileExtensions]::CreateEntryFromFile($zip, "$extSrc\extension.vsixmanifest", 'extension.vsixmanifest')
            foreach ($f in Get-ChildItem $extSrc -Recurse -File | ? Name -ne 'extension.vsixmanifest') {
                $rel = 'extension/' + $f.FullName.Substring($extSrc.Length + 1).Replace('\', '/')
                [void][IO.Compression.ZipFileExtensions]::CreateEntryFromFile($zip, $f.FullName, $rel)
            }
        } finally { $zip.Dispose() }
        & $code --install-extension $vsix --force | Out-Null
        if ($LASTEXITCODE -eq 0) { Ok "확장 프로그램 설치함 (local.summer-green-theme $ver)" } else { Warn "설치 실패 → VS Code 에서 '... → VSIX에서 설치' 로 $vsix 를 고르세요." }
    }
    try {
        $j = if (Test-Path $vs) { Read-Json $vs } else { @{} }
        if ($j['workbench.colorTheme'] -eq 'Summer Green') { Skip 'colorTheme 이미 적용됨' }
        else { $j['workbench.colorTheme'] = 'Summer Green'; Save-Json $vs $j; Ok 'colorTheme = Summer Green' }
    } catch { Warn "자동 수정 실패: $($_.Exception.Message) → Ctrl+K Ctrl+T 에서 Summer Green 을 고르세요." }
}

Write-Host "`n완료! 새 PowerShell 탭 / VS Code를 다시 열고, Claude Code를 다시 시작하면 반영됩니다." -ForegroundColor Green
