# oh-my-posh 프롬프트 (Powerlevel10k rainbow 스타일, 2줄) - PowerShell 7 전용
#   테마 파일: summer.omp.json(여름 초록) / p10k.omp.json(기존 다색) / rainbow.omp.json
#   되돌리려면 아래 파일명만 바꾸면 된다.
oh-my-posh init pwsh --config "$HOME\.config\ohmyposh\summer.omp.json" | Invoke-Expression

# 여름(초록) 에디션 - 하얀 배경용 글자색
#   추천 글자(아직 입력하지 않은 자동 완성 제안)는 연한 초록
Set-PSReadLineOption -Colors @{ InlinePrediction = '#8FCFA5'; ListPrediction = '#2BA85F'; Selection = "`e[48;2;183;228;199m" }
#   ls 출력: 머리글은 기본값(굵은 초록), 데이터는 터미널 기본 글자색(진한 회색, Windows Terminal 색 구성표),
#   폴더는 굵은 주황색, 특수 파일은 중간 회색
$PSStyle.FileInfo.Directory     = "`e[1;38;2;249;115;22m"     # #F97316
$PSStyle.FileInfo.SymbolicLink  = "`e[38;2;107;114;128m"      # #6B7280
$PSStyle.FileInfo.Executable    = "`e[38;2;107;114;128m"
foreach ($ext in @($PSStyle.FileInfo.Extension.Keys)) { $PSStyle.FileInfo.Extension[$ext] = "`e[38;2;107;114;128m" }

# 커서 색상 (OSC 12) - Windows Terminal 외 터미널(herdr 등)에서도 적용
#   하얀 배경에서 보이도록 진한 노랑(앰버). 어두운 배경이면 #FFFF00
[Console]::Write("`e]12;#F59E0B`a")
