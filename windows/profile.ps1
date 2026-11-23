# 自动设置控制台编码为 UTF-8（解决中文乱码）
try {
    chcp 65001 | Out-Null  # | Out-Null 隐藏 chcp 命令的输出（只执行，不显示）
} catch {
    Write-Host "⚠️ 设置编码失败：$_" -ForegroundColor Red
}

# 可选：额外设置 PowerShell 自身的输出编码（双重保障）
$OutputEncoding = [Console]::OutputEncoding = [Console]::InputEncoding = [System.Text.UTF8Encoding]::new()

Set-PSReadLineOption -EditMode Vi
if (-not $env:EDITOR)       { $env:EDITOR       = 'nvim' }
if (-not $env:VISUAL)       { $env:VISUAL       = 'nvim' }
Set-PSReadLineKeyHandler -Key "Ctrl+e" -Function ViEditVisually # CTRL-E enters current line buffer editor
Set-PSReadLineKeyHandler -Chord Ctrl+w -Function BackwardDeleteWord
Set-PSReadLineKeyHandler -Chord Ctrl+h -Function BackwardDeleteChar

if (-not $env:PDFVIEWER)    { $env:PDFVIEWER    = 'SumatraPDF' }
if (-not $env:FILE_MANAGER) { $env:FILE_MANAGER = 'lf' }
if (-not $env:MANPAGER) { $env:MANPAGER = 'nvim --clean' }
$env:LESSCHARSET="utf-8"

#################################### alias #####################################

Set-Alias -Name c -Value clear
Set-Alias -Name pt -Value python
Set-Alias -Name v -Value nvim
Set-Alias -Name 要 -Value nvim
Set-Alias -Name ga -Value lazygit
Set-Alias -Name g -Value git
Set-Alias -Name za -Value sumatrapdf
Set-Alias -Name gg -Value gitui
Set-Alias -Name co -Value cargo
Set-Alias -Name so -Value scoop

function TurnOff-Screen {
    (Add-Type '[DllImport("user32.dll")]public static extern int SendMessage(int hWnd, int hMsg, int wParam, int lParam);' -Name ScreenApi -Pas)::SendMessage(-1,0x0112,0xF170,2)
}

function RmNvimShada {
  $ShadaPath = 'C:\Users\Administrator\AppData\Local\nvim-data\shada\main.shada.tmp.X'
  if (Test-Path $ShadaPath) {
    Remove-Item $ShadaPath -Force
      }
}

function Go-To-Parent-Directory {
    Set-Location ..
}
Set-Alias -Name d -Value Go-To-Parent-Directory

function Copy-CurrentPathToClipboard {
    try {
        $currentPath = Get-Location | Select-Object -ExpandProperty Path
        $currentPath | Set-Clipboard
        Write-Output $currentPath
    }
    catch {
        Write-Error "Error: $_"
    }
}
Set-Alias -Name pwdc -Value Copy-CurrentPathToClipboard

function New-DirectoryAndSetLocation {
    [CmdletBinding()]
    param (
        [Parameter(Mandatory = $true, ValueFromPipeline = $true, ValueFromPipelineByPropertyName = $true)]
        [string]$Path
    )

    try {
        $createdDir = New-Item -ItemType Directory -Force -Path $Path
        Set-Location -Path $createdDir.FullName
    }
    catch {
        Write-Error "Error: $_"
    }
}
Set-Alias -Name mcd -Value New-DirectoryAndSetLocation


Set-PSReadLineOption -Colors @{
    Command = 'Green'           # 命令（如 Get-Process）
}

Set-PSReadLineKeyHandler -Key Ctrl+W -Function BackwardDeleteWord
Set-PSReadLineKeyHandler -Key Ctrl+D -Function DeleteCharOrExit
Set-PSReadLineKeyHandler -Chord 'Ctrl+i' -Function AcceptSuggestion

################################################################################

function Activate-Venv {
    $cwd = (Get-Location).Path
    $root = $cwd.Drive.Root
    $venvPath = $null

    # 递归向上查找.venv目录
    while ($true) {
        $scriptsPath = Join-Path $cwd ".venv\Scripts"

        if (Test-Path $scriptsPath) {
            $venvPath = (Get-Item $scriptsPath).FullName
            break
        }

        $cwd = (Split-Path $cwd -Parent)
        if ([string]::IsNullOrEmpty($cwd) -or $cwd -eq $root) { break }
    }

    if ($venvPath) {
        $activatePath = Join-Path $venvPath "Activate.ps1"
        if (Test-Path $activatePath) {
            & $activatePath
        } else {
            Write-Host "找到.venv目录: $venvPath，但未找到激活脚本"
        }
    } else {
        Write-Host "当前盘符下未找到.venv目录"
    }
}

Set-Alias -Name va -Value Activate-Venv
Set-Alias -Name 以来 -Value Activate-Venv
Set-Alias -Name vd -Value deactivate
Set-Alias -Name 这里 -Value deactivate

##################################### fzf ######################################

# 让 powershell 默认输出 utf8 编码，不然 fzf 会乱码
# Reference:
  # https://reine-ishyanami.github.io/blogs/ops/powershellUtf8.html
  # https://github.com/junegunn/fzf/pull/3951
[Console]::OutputEncoding = [System.Text.Encoding]::UTF8

function Invoke-FzfWith {
    param(
        [Parameter(Mandatory)]
        [string]$Opener,
        [Parameter(Mandatory = $false)]
        [string]$Query = ''
    )

    $file = fzf --reverse --query $Query
    if (-not [string]::IsNullOrWhiteSpace($file)) {
        $file = Resolve-Path $file -ErrorAction Stop
        $dir  = Split-Path $file -Parent
        switch ($Opener.ToLower()) {
            'cd' { Set-Location $dir }
            default {
                & $Opener $file
            }
        }
    }
}

function fv {param([Parameter(Mandatory = $false)][string]$Query = '')
  Invoke-FzfWith $env:EDITOR $Query}
function fcd {param([Parameter(Mandatory = $false)][string]$Query = '')
  Invoke-FzfWith 'cd' $Query}
function fz {param([Parameter(Mandatory = $false)][string]$Query = '')
  Invoke-FzfWith $env:PDFVIEWER $Query}

function vv {
    param(
        [Parameter(Mandatory = $false)]
        [string]$Query = ''
    )
    if (Test-Path "C:\Users\Administrator\Desktop\dotfiles") {
        Set-Location "C:\Users\Administrator\Desktop\dotfiles"
    } elseif (Test-Path "D:\projects\dotfiles") {
        Set-Location "D:\projects\dotfiles"
    }
    Invoke-FzfWith $env:EDITOR $Query
    Pop-Location
}

function nq {
    param(
        [Parameter(Mandatory)]
        [string]$Pattern
    )
    $tempFile = New-TemporaryFile
    $qflist = rg --vimgrep --smart-case $Pattern
    if ($qflist) {
        $qflist | Out-File $tempFile -Encoding UTF8
        nvim -q $tempFile
    }
}

##################################### fzf ######################################

$Env:FZF_DEFAULT_COMMAND = "rg --ignore-file `"$Env:USERPROFILE\.ignore`" --files --hidden -L"
$Env:FZF_DEFAULT_OPTS='--tiebreak=end,chunk --bind=ctrl-z:ignore,btab:up,tab:down --cycle --keep-right --info=inline-right --layout=reverse --tabstop=1 --exit-0 --select-1'
$Env:_ZO_FZF_OPTS='--scheme=path --tiebreak=end,chunk --bind=ctrl-z:ignore,btab:up,tab:down --cycle --keep-right --info=inline-right --layout=reverse --tabstop=1 --exit-0 --select-1'

##################################### yazi #####################################

function Invoke-Yazi {
    $tmp = (New-TemporaryFile).FullName
    yazi $args --cwd-file="$tmp"
    $cwd = Get-Content -Path $tmp -Encoding UTF8
    if (-not [String]::IsNullOrEmpty($cwd) -and $cwd -ne $PWD.Path) {
        Set-Location -LiteralPath (Resolve-Path -LiteralPath $cwd).Path
    }
    Remove-Item -Path $tmp
}
Set-Alias -Name r -Value Invoke-Yazi
function Invoke-Item-Dot { Invoke-Item -Path . }
Set-Alias -Name s -Value Invoke-Item-Dot

##################################### prompt ###################################
# 重新定义 prompt: 先写前缀，再移动光标，再写路经
function global:prompt {
    # ---------- 目录提示 ----------
    $loc = $executionContext.SessionState.Path.CurrentLocation;
    $drv = (Get-Location).Drive.Name
    $leaf = Split-Path -Leaf $pwd
    $green = "`e[92m"
    $blue = "`e[38;2;0;95;255m"
    $reset = "`e[0m"

    # ---------- 添加终端工作目录设置 ----------
    # https://learn.microsoft.com/zh-cn/windows/terminal/tutorials/new-tab-same-directory
    $out = ""
    if ($loc.Provider.Name -eq "FileSystem") {
        $out += "$([char]27)]9;9;`"$($loc.ProviderPath)`"$([char]27)\"
    }

    # ---------- 构建提示文本 ----------
    $promptText = "${green}${drv}${reset}:${blue}${leaf}${reset}`$ "

    # ---------- 固定到最底行 ----------
    $host.UI.RawUI.CursorPosition = `
        [System.Management.Automation.Host.Coordinates]::new(
            0,
            $host.UI.RawUI.WindowSize.Height - 1
        )

    # ---------- 输出 ----------
    $out + "$prefix$promptText"
}

#################################### utils #####################################

<#
.SYNOPSIS
  把文件版本号自动 +1 或初始化为 _v2
.EXAMPLE
  Bump-Script .\foo_v3.txt .\bar.log
  # 结果：foo_v4.txt, bar_v2.log
#>
function Bump-Script {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory, ValueFromRemainingArguments)]
        [ValidateScript({
            if (-not (Test-Path $_ -PathType Leaf)) {
                throw "'$_' 不是文件"
            }
            $true
        })]
        [string[]]$Path
    )

    foreach ($item in $Path) {
        $file = Get-Item $item
        $name = $file.BaseName          # 不含扩展名
        $ext  = $file.Extension         # 含点

        if ($name -match '_v(\d+)$') {
            $current = [int]$Matches[1]
            $newName = $name -replace '_v\d+$', "_v$($current + 1)"
        } else {
            $newName = "${name}_v2"
        }

        $newFull = Join-Path $file.Directory.FullName ($newName + $ext)

        if (Test-Path $newFull) {
            Write-Warning "已存在 $newFull，跳过 $($file.Name)"
            continue
        }

        Rename-Item -LiteralPath $file.FullName -NewName $newFull
        Write-Host "重命名：$($file.Name)  -->  $(Split-Path $newFull -Leaf)"
    }
    $newFull | Set-Clipboard
}

function cf {
    param([scriptblock]$sb)
    $path = [System.IO.Path]::GetTempFileName()
    & $sb | Out-File -FilePath $path -Encoding utf8
    return $path
# process substitution <() as in bash
# Example usage (mimicking <(ls))
# diff (cf { ls C:\ }) (cf { ls D:\ })
}

#####################################软链接#####################################

function Link-File {
    param (
        [Parameter(Mandatory=$true)]
        [string]$FROM,
        
        [Parameter(Mandatory=$true)]
        [string]$TO
    )

    try {
        # 检查源路径是否存在
        if (-not (Test-Path -Path $FROM)) {
            throw "Source path '$FROM' does not exist."
        }

        # 获取源路径的绝对路径（确保是字符串，不是对象）
        try {
            $FROM = (Resolve-Path -Path $FROM -ErrorAction Stop).Path
        }
        catch {
            throw "Failed to resolve source path: $_"
        }

        # 获取目标目录
        $linkDir = Split-Path -Parent $TO
        if ($linkDir -and (-not (Test-Path -Path $linkDir))) {
            New-Item -ItemType Directory -Path $linkDir -Force | Out-Null
        }

        # 如果目标已存在，删除它
        if (Test-Path -Path $TO) {
            Remove-Item -Path $TO -Recurse -Force
        }

        # 判断源是文件还是目录
        $item = Get-Item -Path $FROM
        $linkType = if ($item.PSIsContainer) { 'Directory' } else { 'File' }

        # 创建链接
        if ($linkType -eq 'Directory') {
            # 目录使用 Junction
            New-Item -ItemType Junction -Path $TO -Target $FROM -ErrorAction Stop | Out-Null
            Write-Host "✅ Directory junction created: '$TO' -> '$FROM'" -ForegroundColor Green
        } else {
            # 文件使用 SymbolicLink
            New-Item -ItemType SymbolicLink -Path $TO -Target $FROM -ErrorAction Stop | Out-Null
            Write-Host "✅ File symbolic link created: '$TO' -> '$FROM'" -ForegroundColor Green
        }
    }
    catch {
        Write-Error "Failed to create link: $_"
        return $false
    }
    
    return $true
}

Set-PSReadLineOption -HistoryNoDuplicates
Set-PSReadLineOption -MaximumHistoryCount 10000

#################################### zoxide ####################################

Set-Alias -Name 可 -Value __zoxide_z


$Env:GIT_EDITOR = "nvim"

# zoxide
Invoke-Expression (& { (zoxide init powershell | Out-String) })

################################## cpython ##################################
# 本地构建的 CPython 调用封装（对应 fish 里的 pd / pm / pu / ps 缩写）
#
# 逻辑（与 fish 版一致）：
#   - 当当前目录位于 CPython 源码树下（即其父目录等于 $CPythonRoot）时，
#     使用当前目录里刚构建好的 ./python（或 ./python.exe）
#   - 否则使用树外已构建好的 $CPythonMain
#
# ⚠️ 在 Windows 上请把下面两个路径改成你本机的实际位置，
#    并且 Windows 构建产物带 .exe 后缀（脚本已自动处理）。
$CPythonRoot = 'C:/Users/tanloong/projects/cpython'                 # cpython 源码树根目录
$CPythonMain = 'C:/Users/tanloong/projects/cpython/main/python'     # 树外构建的可执行文件

function Get-CpythonBinary {
    $parent = Split-Path -Parent (Get-Location).Path
    $bin = if ($parent -eq $CPythonRoot) { './python' } else { $CPythonMain }
    # Windows 上构建产物带 .exe 后缀
    if ($IsWindows -and (Test-Path "$bin.exe")) { "$bin.exe" } else { $bin }
}

# pd -> 直接运行本地构建的 python
function pd { & (Get-CpythonBinary) @args }

Set-PSReadLineKeyHandler -Chord Tab -Function MenuComplete
Register-ArgumentCompleter -CommandName git -Native -ScriptBlock {
    param($wordToComplete, $CommandAst, $CursorPosition)
    return (Complete-Git -CommandAst $CommandAst -CursorPosition $CursorPosition)
}
