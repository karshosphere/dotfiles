
#- NAVIGATE --------------------------------------------------------------------
#- file processing and navigation ----------------------------------------------

# Faaster Navigate -------------------------------------------------------------

cdir() {
    mkdir -p -- "$1" && cd -- "$1"
}

count() {
    ls -- "${1:-.}" | wc -l | tr -d ' '
}

# Picks a subdirectory of the current one with fzf
_cd_pick() {
    local layout=(--height=40% --preview-window=right:50%:wrap)
    (( COLUMNS < 150 )) && layout=(--height=85% --preview-window=down:70%:wrap)

    print -rl -- *(-/N) |
        fzf --border=rounded $layout \
            --preview="eza -T --color=always --icons=always -L 1 {}"
}

# The stack keeps its order while cd -N and cd +N move along it; a plain cd puts its directory on top
# -U drops the older copy of a directory, and re-sourcing keeps the current stack
typeset -gaU _cd_dirs=(${_cd_dirs:-$PWD})
typeset -gi _cd_pos=${_cd_pos:-1} _cd_max=10

_cd_record() {
    [[ -n $_cd_skip ]] && return
    _cd_dirs=($PWD $_cd_dirs)
    _cd_dirs=($_cd_dirs[1,_cd_max])
    _cd_pos=1
}
chpwd_functions=(${chpwd_functions:#_cd_record} _cd_record)

# pushd and popd are for temporary trips, so they keep zsh's own stack and stay off this one
pushd() { local _cd_skip=1; builtin pushd "$@" }
popd() { local _cd_skip=1; builtin popd "$@" }

# Moves by an offset, stopping at either end; unreachable entries on the way are dropped and the next one tried
_cd_jump() {
    local target=$(( _cd_pos + $1 )) _cd_skip=1
    while true; do
        (( target = target < 1 ? 1 : target > ${#_cd_dirs} ? ${#_cd_dirs} : target ))
        builtin cd -- "$_cd_dirs[target]" 2>/dev/null && { _cd_pos=$target; return }
        (( target == _cd_pos )) && return 1

        _cd_dirs[target]=()
        (( target < _cd_pos )) && (( _cd_pos--, target-- ))
    done
}

# Bare cd opens the picker, cd -N and cd +N move down and up the stack (N defaults to 1), the rest is builtin cd
cd() {
    if (( $# == 0 )); then
        local pick
        pick=$(_cd_pick) && [[ -n $pick ]] && builtin cd -- "$pick"
    elif [[ $# == 1 && $1 == -(<->|) ]]; then
        _cd_jump ${${1#-}:-1}
    elif [[ $# == 1 && $1 == +(<->|) ]]; then
        _cd_jump -${${1#+}:-1}
    else
        builtin cd "$@"
    fi
}

# Every form of dirs shows this stack, since its numbers are the ones cd takes
dirs() {
    local i dist blue= reset=
    [[ -t 1 ]] && blue=$'\e[34m' reset=$'\e[0m'

    for i in {1..$#_cd_dirs}; do
        dist=$(( i - _cd_pos ))
        if (( i == _cd_pos )); then
            print -r -- "${blue}0  ${(D)_cd_dirs[i]}${reset}"
        else
            print -r -- "${dist#-}  ${(D)_cd_dirs[i]}"
        fi
    done
}

# cd -<tab> and cd +<tab> offer the entries in that direction in yellow, with the rest of the stack shown around them
_cd_complete() {
    if (( CURRENT != 2 )) || [[ $PREFIX != [-+](<->|) ]]; then
        _cd
        return
    fi

    local sign=$PREFIX[1] i dist line
    local -a before after words shown
    for i in {1..$#_cd_dirs}; do
        dist=$(( i - _cd_pos ))
        dist=${dist#-}
        line="$dist  ${(D)_cd_dirs[i]}"
        if (( i == _cd_pos )); then
            line="%F{blue}${line//\%/%%}%f"
        elif [[ $sign == - && i -gt _cd_pos || $sign == + && i -lt _cd_pos ]]; then
            words+=($sign$dist) shown+=($line)
            continue
        else
            line=${line//\%/%%}
        fi
        (( $#words )) && after+=($line) || before+=($line)
    done

    zmodload -i zsh/complist
    _comp_colors=("(cd-stack)=*=33" $_comp_colors)

    # One group per plain line, as a multi-line message indents every line after the first
    i=0
    for line in $before; do compadd -V cd-before-$((++i)) -x "$line"; done
    compadd -V cd-stack -l -d shown -a words
    for line in $after; do compadd -V cd-after-$((++i)) -x "$line"; done
}

# A git alias runs in a child process and cannot cd, so the script prints the path instead
gw() {
    local dir
    dir=$("$GISTS/git_fuzzy.sh" worktree_switch "$@") && [[ -n $dir ]] && cd -- "$dir"
}

alias conf="cd $DOTFILES"
