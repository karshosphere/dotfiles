#- Initialise ------------------------------------------------------------------
#- initialise common defaults --------------------------------------------------

# Global Variables -------------------------------------------------------------

# ZSH history
HISTFILE="$HOME/.local/share/zhistory"
HISTSIZE=1000
SAVEHIST=1000
setopt HIST_IGNORE_DUPS
setopt HIST_IGNORE_ALL_DUPS

# XDG cache (completion dump and completion cache live here)
: ${XDG_CACHE_HOME:="$HOME/.cache"}
export XDG_CACHE_HOME
[[ -d "$XDG_CACHE_HOME/zsh" ]] || mkdir -p "$XDG_CACHE_HOME/zsh"

export FZF_DEFAULT_OPTS="-i --cycle --ansi --color=dark --layout=reverse\
    --pointer='▶ ' --prompt='  ' --bind=alt-j:down,alt-k:up"
export FZF_DEFAULT_COMMAND='find . -maxdepth 1 ! -path "*git*"'
export FZF_ALT_C_COMMAND=""
export GPG_TTY=$TTY     # $TTY is a zsh param: no fork, unlike $(tty)


# Integrations -----------------------------------------------------------------

# Plugins
# -dmp: deferred files never touch the prompt, so skip re-running precmd (a git status in a repo) after each
source "$DOTFILES/zplugins/defer/zsh-defer.plugin.zsh"
zsh-defer -dmp source "$DOTFILES/zplugins/highlighting/zsh-syntax-highlighting.zsh"
zsh-defer -dmp source "$DOTFILES/zplugins/devedit/devedit.zsh"

# Other Configs
source "$DOTFILES/zsh/prompt.zsh"
zsh-defer -dmp source "$DOTFILES/zsh/navigations.zsh"  # file processing
zsh-defer -dmp source "$DOTFILES/zsh/defines.zsh"      # common basic defines
zsh-defer -dmp source "$DOTFILES/zsh/management.zsh"   # manage config files
zsh-defer -dmp source "$DOTFILES/zsh/convenience.zsh"  # aliases & keybinds
zsh-defer -dmp source "$DOTFILES/zsh/devenv.zsh"       # development shortcuts
zsh-defer -dmp source "$DOTFILES/zsh/projects.zsh"     # pinit, pupdate, bench
[[ -r "$DOTFILES/zsh/hacks.zsh" ]] &&
    zsh-defer -dmp source "$DOTFILES/zsh/hacks.zsh"    # machine-local, may be absent

# -d is the only way to place the dump file. A bare path argument ends
# compinit option parsing and is dropped, so the dump would land in ~/.zcompdump.
compinit_cached() {
    local dump="$XDG_CACHE_HOME/zsh/zcompdump-$ZSH_VERSION" dir check=-C
    autoload -Uz compinit

    # The audit and full rescan only rerun once a completion directory changes, so new ones still get picked up
    for dir in $fpath; do
        [[ ! -e $dump || $dir -nt $dump ]] && { check=; break }
    done
    compinit $check -d "$dump"

    [[ $dump.zwc -nt $dump ]] || zcompile "$dump"
}

# fzf --zsh prints the same script every time, so it is kept until fzf itself is upgraded
fzf_cached() {
    local cache="$XDG_CACHE_HOME/zsh/fzf.zsh"
    (( $+commands[fzf] )) || return

    if [[ ! -e $cache || $commands[fzf] -nt $cache ]]; then
        fzf --zsh > "$cache" && zcompile "$cache"
    fi
    source "$cache"
}

# other modules to lazy load
zsh-defer -dmp -t 0 -c '
    # more advanced auto-complete behavirour
    zstyle ":completion:*" matcher-list "m:{a-z}={A-Za-z}"
    zstyle ":completion:*" menu select
    zstyle ":completion:*" list-colors "${(s.:.)LS_COLORS}"
    zstyle ":completion:*" use-cache on
    zstyle ":completion:*" cache-path "$XDG_CACHE_HOME/zsh/zcompcache"

    compinit_cached
    compdef _cd_complete cd
    compdef g=git

    # Fetch when not in Herdr
    [[ -z "$HERDR_ENV" && -r "$DOTFILES/fetch.sh" ]] && bash "$DOTFILES/fetch.sh"

    zsh-defer -dmp fzf_cached
'
