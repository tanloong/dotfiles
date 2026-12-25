@echo off
doskey c=cls
doskey clear=cls
doskey ls=ls.exe --color --classify
doskey pwdc=pwd ^| tr -d "\n" ^| clip
doskey d=cd ..
doskey v=nvim $*
doskey g=git $*
doskey ga=lazygit $*
doskey gg=gitui $*
doskey co=cargo $*
doskey so=scoop $*
doskey za=sumatrapdf $*
doskey r=yazi $*
doskey s=start .

if not defined EDITOR       set "EDITOR=nvim -u NONE"
if not defined VISUAL       set "VISUAL=nvim -u NONE"
if not defined PDFVIEWER    set "PDFVIEWER=SumatraPDF"
if not defined MANPAGER     set "MANPAGER=nvim --clean"
set "LESSCHARSET=utf-8"
set "FZF_DEFAULT_COMMAND=rg --ignore-file ""%USERPROFILE%\.ignore"" --files --hidden -L"
set "FZF_DEFAULT_OPTS=--tiebreak=end,chunk --bind=ctrl-z:ignore,btab:up,tab:down --cycle --keep-right --info=inline-right --layout=reverse --tabstop=1 --exit-0 --select-1"
set "_ZO_FZF_OPTS=--scheme=path --tiebreak=end,chunk --bind=ctrl-z:ignore,btab:up,tab:down --cycle --keep-right --info=inline-right --layout=reverse --tabstop=1 --exit-0 --select-1"
set "GIT_EDITOR=nvim -u NONE"
