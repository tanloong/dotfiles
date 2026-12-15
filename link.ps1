function Link-File {
    param (
        [string]$FROM,
        [string]$TO
    )

    if (-not (Test-Path $FROM)) {
        Write-Error "Source path '$FROM' does not exist."
        return
    }

    $linkType = if ((Get-Item $FROM).PSIsContainer) { 'Directory' } else { 'SymbolicLink' }

    $linkDir = Split-Path -Parent $TO
    New-Item -ItemType Directory -Path $linkDir -Force | Out-Null

    if (Test-Path $TO) {
        Remove-Item $TO -Recurse -Force
    }

    # For directories, use Junctions (more compatible on Windows if not in Developer Mode)
    if ($linkType -eq 'Directory') {
        New-Item -ItemType Junction -Path $TO -Target $FROM | Out-Null
    } else {
        New-Item -ItemType SymbolicLink -Path $TO -Target $FROM | Out-Null
    }

    Write-Host "Linked '$TO' -> '$FROM'"
}


$currFolder = Split-Path -Parent $MyInvocation.MyCommand.Path
Link-File -FROM (Join-Path $currFolder "windows" "profile.ps1") -TO $PROFILE
Link-File -FROM (Join-Path $currFolder "windows" ".gitconfig") -TO "$env:USERPROFILE\.gitconfig"
Link-File -FROM (Join-Path $currFolder ".config" "nvim") -TO "$env:LOCALAPPDATA\nvim"

# clice reads its config only from the project (clice.toml or .clice/config.toml),
# so link the CPython one from dotfiles into that path. CPYTHON_ROOT overrides the
# usual checkout location on another machine.
$cpythonRoot = if ($env:CPYTHON_ROOT) { $env:CPYTHON_ROOT } else { Join-Path $env:USERPROFILE "projects\cpython\main" }
$cpythonClice = Join-Path $cpythonRoot ".clice\config.toml"
if (Test-Path (Split-Path -Parent $cpythonClice)) {
    $cliceSource = Join-Path $currFolder ".config\clice\cpython.toml"
    if (Test-Path $cpythonClice) { Remove-Item $cpythonClice -Force }
    try {
        New-Item -ItemType SymbolicLink -Path $cpythonClice -Target $cliceSource -ErrorAction Stop | Out-Null
    }
    catch {
        # File symlinks need Developer Mode or admin; a hard link works on the same volume.
        New-Item -ItemType HardLink -Path $cpythonClice -Target $cliceSource | Out-Null
    }
    # Keep the project-local config out of Git via .git/info/exclude (never pushed).
    $exclude = Join-Path $cpythonRoot ".git\info\exclude"
    if (Test-Path (Split-Path -Parent $exclude)) {
        $lines = if (Test-Path $exclude) { @(Get-Content $exclude) } else { @() }
        if ($lines -notcontains ".clice/") { Add-Content $exclude "`n.clice/" }
    }
    Write-Host "Linked '$cpythonClice' -> '$cliceSource'"
}

Link-File -FROM (Join-Path $currFolder ".config" "nushell") -TO "$env:APPDATA\nushell"
Link-File -FROM (Join-Path $currFolder ".config" "uv") -TO "$env:APPDATA\uv"
Link-File -FROM (Join-Path $currFolder ".pip" "pip.conf") -TO "C:\ProgramData\pip\pip.ini"
Link-File -FROM (Join-Path $currFolder "windows" "opout.bat") -TO "$env:USERPROFILE\AppData\Local\Microsoft\WindowsApps\opout.bat"
Link-File -FROM (Join-Path $currFolder "windows" "undo-clean.ps1") -TO "$env:USERPROFILE\AppData\Local\Microsoft\WindowsApps\undo-clean.ps1"
Link-File -FROM (Join-Path $currFolder ".local" "share" "words.txt") -TO (Join-Path $env:HomeDrive $env:HomePath ".local" "share" "words.txt")

# yazi
Link-File -FROM (Join-Path $currFolder ".config" "yazi") -TO "$env:APPDATA\yazi\config"

# gitui
Link-File -FROM (Join-Path $currFolder ".config" "gitui") -TO "$env:APPDATA\gitui"

# ripgrep ignore pattern
Link-File -FROM (Join-Path $currFolder ".ignore") -TO "$env:USERPROFILE\.ignore"

# zh_huma.lua
$huma_char = Join-Path $currFolder ".local/share/fcitx5/table/huma-char.txt"
$huma_hop = Join-Path $currFolder ".local/share/nvim/lazy/hop.nvim/lua/hop/mappings/zh_huma.lua"
New-Item -ItemType Directory -Path (Split-Path -Parent $huma_hop) -Force | Out-Null
$gawk_script = Join-Path $currFolder "huma2hop.gawk"
if ( (Test-Path $huma_char) -and ( (-not (Test-Path $huma_hop)) -or ((Get-Item $huma_char).LastWriteTime -gt (Get-Item $huma_hop).LastWriteTime))) { & gawk -f $gawk_script -- $huma_char | Out-File -FilePath $huma_hop -Encoding utf8 -Force }
Link-File -FROM $huma_hop -TO (Join-Path $env:LOCALAPPDATA "nvim-data\lazy\hop.nvim\lua\hop\mappings\zh_huma.lua")
# vim.pack location (after lazy.nvim -> vim.pack migration, hop.nvim lives here)
Link-File -FROM $huma_hop -TO (Join-Path $env:LOCALAPPDATA "nvim-data\site\pack\core\opt\hop.nvim\lua\hop\mappings\zh_huma.lua")

# komorebi
# Link-File -FROM (Join-Path $currFolder "windows" "komorebi" "komorebi.json") -TO "$env:USERPROFILE\komorebi.json"
# Link-File -FROM (Join-Path $currFolder "windows" "komorebi" "komorebi.bar.json") -TO "$env:USERPROFILE\komorebi.bar.json"
# Link-File -FROM (Join-Path $currFolder "windows" "komorebi" "komorebi.ahk") -TO "$env:USERPROFILE\komorebi.ahk"
Link-File -FROM (Join-Path $currFolder "windows" "komorebi" "basic.ahk") -TO "$env:USERPROFILE\basic.ahk"
# if (-not (Test-Path (Join-Path -Path $env:USERPROFILE -ChildPath "applications.json"))) { komorebic.exe fetch-asc }

# glazewm
# Link-File -From (Join-Path $currFolder "windows" ".glzr" "glazewm" "config.yaml") -TO "$env:USERPROFILE\.glzr\glazewm\config.yaml"

# pynvim
# $pynvimInstalled = uv run -m pip show pynvim 2>$null
# if (-not $pynvimInstalled) {
#     Write-Host "pynvim not found. Installing..."
#     uv run -m pip install pynvim
# } else {
#     Write-Host "pynvim is already installed."
# }

# im-select
# $targetPath = Join-Path -Path $env:USERPROFILE -ChildPath "AppData\Local\Microsoft\WindowsApps"
# $filePath = Join-Path -Path $targetPath -ChildPath "im-select.exe"
# $downloadUrl = "https://raw.githubusercontent.com/daipeihust/im-select/master/win/out/x86/im-select.exe"  
# if (-not (Test-Path $filePath)) {
#     Write-Host "im-select.exe 不存在，开始下载..."
#     if (-not (Test-Path $targetPath)) { New-Item -ItemType Directory -Path $targetPath | Out-Null }
#     try {
#         Invoke-WebRequest -Uri $downloadUrl -OutFile $filePath -UseBasicParsing
#         Write-Host "下载完成，文件已保存到 $filePath"
#     }
#     catch {
#         Write-Host "下载失败：$_"
#     }
# }

Link-File -From (Join-Path $currFolder ".inputrc") -TO "$env:USERPROFILE\.inputrc"
Link-File -From (Join-Path $currFolder "windows" "clink" "profile.lua") -TO "$env:LOCALAPPDATA\clink\profile.lua"
Link-File -From (Join-Path $currFolder "windows" "clink" "zoxide.lua") -TO "$env:LOCALAPPDATA\clink\zoxide.lua"
Link-File -From (Join-Path $currFolder "windows" "clink" "clink_settings") -TO "$env:LOCALAPPDATA\clink\clink_settings"
Link-File -From (Join-Path $currFolder "windows" "clink" "clink_start.cmd") -TO "$env:LOCALAPPDATA\clink\clink_start.cmd"
