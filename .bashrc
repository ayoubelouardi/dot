# ~/.bashrc: executed by bash(1) for non-login shells.
# see /usr/share/doc/bash/examples/startup-files (in the package bash-doc)
# for examples

# If not running interactively, don't do anything
case $- in
    *i*) ;;
      *) return;;
esac

# don't put duplicate lines or lines starting with space in the history.
# See bash(1) for more options
HISTCONTROL=ignoreboth

# append to the history file, don't overwrite it
shopt -s histappend

# for setting history length see HISTSIZE and HISTFILESIZE in bash(1)
HISTSIZE=1000
HISTFILESIZE=2000

# check the window size after each command and, if necessary,
# update the values of LINES and COLUMNS.
shopt -s checkwinsize

# If set, the pattern "**" used in a pathname expansion context will
# match all files and zero or more directories and subdirectories.
#shopt -s globstar

# make less more friendly for non-text input files, see lesspipe(1)
#[ -x /usr/bin/lesspipe ] && eval "$(SHELL=/bin/sh lesspipe)"

# set variable identifying the chroot you work in (used in the prompt below)
if [ -z "${debian_chroot:-}" ] && [ -r /etc/debian_chroot ]; then
    debian_chroot=$(cat /etc/debian_chroot)
fi

# set a fancy prompt (non-color, unless we know we "want" color)
case "$TERM" in
    xterm-color|*-256color) color_prompt=yes;;
esac

# uncomment for a colored prompt, if the terminal has the capability; turned
# off by default to not distract the user: the focus in a terminal window
# should be on the output of commands, not on the prompt
force_color_prompt=yes

if [ -n "$force_color_prompt" ]; then
    if [ -x /usr/bin/tput ] && tput setaf 1 >&/dev/null; then
	# We have color support; assume it's compliant with Ecma-48
	# (ISO/IEC-6429). (Lack of such support is extremely rare, and such
	# a case would tend to support setf rather than setaf.)
	color_prompt=yes
    else
	color_prompt=
    fi
fi

if [ "$color_prompt" = yes ]; then
    PS1='${debian_chroot:+($debian_chroot)}\[\033[38;5;220m\]\u@\h\[\033[00m\]:\[\033[01;34m\]\W\[\033[00m\]\$ '
else
    PS1='${debian_chroot:+($debian_chroot)}\u@\h:\w\$ '
fi
unset color_prompt force_color_prompt

# If this is an xterm set the title to user@host:dir
case "$TERM" in
xterm*|rxvt*)
    PS1="\[\e]0;${debian_chroot:+($debian_chroot)}\u@\h: \w\a\]$PS1"
    ;;
*)
    ;;
esac

# colored GCC warnings and errors
export GCC_COLORS='error=01;31:warning=01;35:note=01;36:caret=01;32:locus=01:quote=01'


# Alias definitions.
# You may want to put all your additions into a separate file like
# ~/.bash_aliases, instead of adding them here directly.
# See /usr/share/doc/bash-doc/examples in the bash-doc package.

if [ -f ~/.bash_aliases ]; then
    . ~/.bash_aliases
fi

# enable programmable completion features (you don't need to enable
# this, if it's already enabled in /etc/bash.bashrc and /etc/profile
# sources /etc/bash.bashrc).
if ! shopt -oq posix; then
  if [ -f /usr/share/bash-completion/bash_completion ]; then
    . /usr/share/bash-completion/bash_completion
  elif [ -f /etc/bash_completion ]; then
    . /etc/bash_completion
  fi
fi


# vi mode in bash 
set -o vi

# add sbin to the PATH
export PATH=$PATH:/sbin:/usr/sbin

# Prepend a directory to PATH only once (no duplicate .local/bin entries).
path_prepend() {
    case ":$PATH:" in
        *":$1:"*) return ;;
    esac
    PATH="$1:$PATH"
}

for _bindir in "$HOME/.local/bin" "$HOME/bin"; do
    [ -d "$_bindir" ] && path_prepend "$_bindir"
done
unset _bindir


# NVM
[ -r "$HOME/.config/dot/script/nvm.sh" ] && . "$HOME/.config/dot/script/nvm.sh"

# Go (conditionally add if installed in standard location)
[ -d "/usr/local/go/bin" ] && export PATH="$PATH:/usr/local/go/bin"

# PHP (Herd Lite)
export PATH="$HOME/.config/herd-lite/bin:$PATH"
export PHP_INI_SCAN_DIR="$HOME/.config/herd-lite/bin:$PHP_INI_SCAN_DIR"

# FzF 
if type rg &> /dev/null; then                                                 
    export FZF_DEFAULT_COMMAND='rg --files'                                     
    export FZF_DEFAULT_OPTS='-m'                                                
fi


# for sway 
# see: https://github.com/swaywm/sway/wiki#gtk-applications-take-20-seconds-to-start
export GTK_USE_PORTAL=0

# opencode (legacy install location)
[ -d "$HOME/.opencode/bin" ] && path_prepend "$HOME/.opencode/bin"

# completions shipped in the dotfiles repo (ollama, zellij, opencode, ...)
source_local_completions() {
    local f tool
    while IFS= read -r -d '' f; do
        tool="$(basename "$(dirname "$f")")"
        # These generate completions by executing the tool; skip if absent.
        case "$tool" in
            opencode|exercism) command -v "$tool" >/dev/null 2>&1 || continue ;;
        esac
        source "$f"
    done < <(command find "$HOME/.config/dot" -name 'completions.bash' -type f -print0 2>/dev/null)
}
source_local_completions

# zeroclaw completion (not part of this repo)
[ -r "$HOME/.zeroclaw/completions.bash" ] && source "$HOME/.zeroclaw/completions.bash"

[ -r "$HOME/.cargo/env" ] && . "$HOME/.cargo/env"

# >>> juliaup initialize >>>

# !! Contents within this block are managed by juliaup !!

case ":$PATH:" in
    *":$HOME/.juliaup/bin:"*)
        ;;

    *)
        export PATH="$HOME/.juliaup/bin${PATH:+:${PATH}}"
        ;;
esac

# <<< juliaup initialize <<<

# acme.sh environment (optional tool)
[ -r "$HOME/.acme.sh/acme.sh.env" ] && . "$HOME/.acme.sh/acme.sh.env"
