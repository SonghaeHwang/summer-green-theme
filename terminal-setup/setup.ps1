#Requires -Version 7
# ============================================================
#  터미널 + Claude Code 커스텀 설정 한 번에 적용
#   1. oh-my-posh 설치 + Meslo Nerd Font 설치
#   2. 테마(p10k.omp.json, rainbow.omp.json) → ~\.config\ohmyposh
#   3. PowerShell 7 프로필에 oh-my-posh init 줄 추가
#   4. Windows Terminal의 PowerShell 7 프로필 폰트 지정
#   5. VS Code 터미널 폰트 지정
#   6. Claude Code 상태 표시줄(statusline.js) 설치 + settings.json 등록
#
#  실행 (PowerShell 7에서):
#    pwsh -ExecutionPolicy Bypass -File .\setup.ps1
#  여러 번 실행해도 안전합니다. 이미 적용된 항목은 건너뜁니다.
#  수정하는 설정 파일은 같은 폴더에 .bak 으로 백업합니다.
# ============================================================

$ErrorActionPreference = 'Stop'
$Src  = Join-Path $PSScriptRoot 'files'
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
Copy-Item "$Src\p10k.omp.json", "$Src\rainbow.omp.json" $themeDir -Force
Ok $themeDir

# ── 3. PowerShell 7 프로필 ───────────────────────────────────
Step 'PowerShell 7 프로필'
$prof = $PROFILE.CurrentUserCurrentHost
New-Item -ItemType Directory -Force (Split-Path $prof) | Out-Null
if (-not (Test-Path $prof)) { New-Item -ItemType File $prof | Out-Null }
if ((Get-Content $prof -Raw) -match 'oh-my-posh init') { Skip "이미 적용됨 ($prof)" }
else {
    Backup $prof
    Add-Content $prof -Encoding utf8 @'

# oh-my-posh 프롬프트 (Powerlevel10k 스타일, 2줄) - PowerShell 7 전용
#   이전 테마로 되돌리려면 p10k.omp.json -> rainbow.omp.json
oh-my-posh init pwsh --config "$HOME\.config\ohmyposh\p10k.omp.json" | Invoke-Expression
'@
    Ok "추가함 ($prof)"
}

# ── 4. Windows Terminal 폰트 (PowerShell 7 프로필만) ─────────
Step 'Windows Terminal 폰트'
$wtFiles = Get-ChildItem "$env:LOCALAPPDATA\Packages\Microsoft.WindowsTerminal*\LocalState\settings.json" -ErrorAction SilentlyContinue
if (-not $wtFiles) { Warn 'Windows Terminal 설정 파일이 없습니다. Windows Terminal을 한 번 실행한 뒤 이 스크립트를 다시 실행하세요.' }
foreach ($f in $wtFiles) {
    try {
        $wt = Read-Json $f.FullName
        $targets = @($wt.profiles.list | Where-Object { $_.source -eq 'Windows.Terminal.PowershellCore' -or $_.commandline -match 'pwsh' })
        $changed = $false
        if (-not $targets) {
            # PowerShell 7을 막 설치해 Windows Terminal이 아직 프로필을 만들지 않은 경우: 자동 생성 프로필 항목을 미리 추가
            $p = [ordered]@{ guid = '{574e775e-4f2a-5b96-ac1e-a2962a402336}'; source = 'Windows.Terminal.PowershellCore'; name = 'PowerShell'; hidden = $false; font = @{ face = $Font } }
            $wt.profiles.list = @($wt.profiles.list) + $p
            $wt.defaultProfile = $p.guid
            Save-Json $f.FullName $wt; Ok "PowerShell 7 프로필을 추가하고 기본 프로필로 지정함 ($($f.FullName))"; continue
        }
        foreach ($p in $targets) {
            if ($p.font.face -ne $Font) {
                if (-not $p.font) { $p.font = @{} }
                $p.font.face = $Font; $changed = $true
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
Copy-Item "$Src\statusline.js" $sl -Force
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

Write-Host "`n완료! 새 PowerShell 탭 / VS Code를 다시 열고, Claude Code를 다시 시작하면 반영됩니다." -ForegroundColor Green
