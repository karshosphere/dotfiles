#- NAVIGATE --------------------------------------------------------------------
#- file processing and navigation ----------------------------------------------

# Faster Navigate --------------------------------------------------------------

cdir() {
    mkdir -p -- "$1" && cd -- "$1"
}

count() {
    local -a entries=( "${1:-.}"/*(N) )
    echo $#entries
}

# fzf as the cd walk lays it out, with the preview below on narrow terminals
_cd_fzf() {
    local layout=(--height=40% --preview-window=right:50%:wrap)
    (( COLUMNS < 150 )) && layout=(--height=85% --preview-window=down:70%:wrap)
    fzf --border=rounded $layout "$@"
}

# The current directory is always on top, and cd -N brings entry N up there just as a plain cd would
# -U drops the older copy of a directory, and re-sourcing keeps the current stack
typeset -gaU _cd_dirs=(${_cd_dirs:-$PWD})
typeset -gi _cd_max=10

_cd_record() {
    [[ -n $_cd_skip ]] && return
    _cd_dirs=($PWD $_cd_dirs)
    _cd_dirs=($_cd_dirs[1,_cd_max])
}
chpwd_functions=(${chpwd_functions:#_cd_record} _cd_record)

# pushd and popd are for temporary trips, so they keep zsh's own stack and stay off this one
pushd() { local _cd_skip=1; builtin pushd "$@" }
popd() { local _cd_skip=1; builtin popd "$@" }

# Goes to entry N, the last one if N is past the end; an unreachable entry is dropped and the next one tried
_cd_jump() {
    local target=$(( $1 + 1 ))
    while (( $#_cd_dirs > 1 )); do
        (( target > $#_cd_dirs )) && target=$#_cd_dirs
        builtin cd -- "$_cd_dirs[target]" 2>/dev/null && return
        _cd_dirs[target]=()
    done
    return 1
}

_cd_open() {
    if [[ ! -s $1 || $(file -L -b --mime-encoding -- "$1") != binary ]]; then
        "$EDITOR" -- "$1"
    else
        file -L -- "$1"
    fi
}

# Walks down from base one fzf pick at a time; with files set, files are listed and picking one ends the walk
_cd_walk() {
    local files=$1 base=$2 start=$PWD _cd_skip=1 out key pick
    local -a entries matches

    # A base that is not a directory as typed is a pattern, and has to match exactly one
    if [[ -n $base && ! -d $base ]]; then
        matches=(${~base}(N-/))
        (( $#matches == 1 )) || { print -u2 -r -- "cd: $base matches ${#matches} directories"; return 1 }
        base=$matches[1]
    fi
    [[ -n $base ]] && { builtin cd -- "$base" || return }
    while true; do
        entries=(*(-/N) .*(-/N))
        (( files )) && entries=(${^entries}/ *(N^-/) .*(N^-/))

        # (D) escapes characters such as [ and spaces in the path, so (Q) takes that back off for display
        # backward-delete-char/eof aborts only on an empty query, so exit 130 means up; esc and ctrl-c come back as keys
        out=$(print -rl -- $entries |
            _cd_fzf --prompt="${(Q)${(D)PWD}%/}/ " \
                --expect=tab,enter,esc,ctrl-c,ctrl-g,ctrl-q \
                --bind=backspace:backward-delete-char/eof \
                --preview='if [ -d {} ]; then eza -T --color=always --icons=always -L 1 {}; else bat --color=always --style=plain {}; fi')
        if (( $? == 130 )); then
            builtin cd ..
            continue
        fi

        key=${out%%$'\n'*}
        [[ $out == *$'\n'* ]] && pick=${${out#*$'\n'}%/} || pick=
        [[ $key == (tab|enter) ]] || { builtin cd -- "$start"; return 1 }

        if [[ -n $pick && ! -d $pick ]]; then
            break
        fi
        [[ -n $pick ]] && builtin cd -- "$pick"
        [[ $key == enter ]] && { pick=; break }
    done

    # Only where the walk ends goes on the stack, so the steps on the way are undone first
    local target=$PWD
    builtin cd -- "$start"
    _cd_skip=
    builtin cd -- "$target"
    if [[ -n $pick ]]; then
        _cd_open "$pick"
    fi
}

# Bare cd walks directories, cd -N brings the Nth directory back to the top (N defaults to 1)
# cd * and cd dir/* walk files too; the rest is builtin cd
cd() {
    if (( $# == 0 )); then
        _cd_walk 0
    elif [[ $# == 1 && $1 == -(<->|) ]]; then
        _cd_jump ${${1#-}:-1}
    elif [[ $# == 1 && $1 == (|*/)\* ]]; then
        _cd_walk 1 "${1%\*}"
    else
        # noglob leaves patterns to this point, so a path that exists as typed is never globbed
        builtin cd "$@" 2> /dev/null || builtin cd ${~@}
    fi
}
alias cd='noglob cd'

# Every form of dirs shows this stack, since its numbers are the ones cd takes
dirs() {
    local i blue= reset=
    [[ -t 1 ]] && blue=$'\e[34m' reset=$'\e[0m'

    print -r -- "${blue}0  ${(Q)${(D)_cd_dirs[1]}}${reset}"
    for (( i = 2; i <= $#_cd_dirs; i++ )); do
        print -r -- "$(( i - 1 ))  ${(Q)${(D)_cd_dirs[i]}}"
    done
}

# cd -<tab> offers the stack in yellow, below the current directory
_cd_complete() {
    if (( CURRENT != 2 )) || [[ $PREFIX != -(<->|) ]]; then
        _cd
        return
    fi

    local i line
    local -a words shown
    for (( i = 2; i <= $#_cd_dirs; i++ )); do
        words+=(-$(( i - 1 ))) shown+=("$(( i - 1 ))  ${(Q)${(D)_cd_dirs[i]}}")
    done
    line="0  ${(Q)${(D)_cd_dirs[1]}}"

    zmodload -i zsh/complist
    _comp_colors=("(cd-stack)=*=33" $_comp_colors)

    compadd -V cd-top -x "%F{blue}${line//\%/%%}%f"
    compadd -V cd-stack -l -d shown -a words
}

# A git alias runs in a child process and cannot cd, so the script prints the path instead
cw() {
    local dir
    dir=$("$GISTS/git_fuzzy.sh" worktree_switch "$@") && [[ -n $dir ]] && cd -- "$dir"
}

alias conf="cd $DOTFILES"
