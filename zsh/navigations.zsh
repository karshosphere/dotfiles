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

# fzf as both cd pickers lay it out, with the preview below on narrow terminals
_cd_fzf() {
    local layout=(--height=40% --preview-window=right:50%:wrap)
    (( COLUMNS < 150 )) && layout=(--height=85% --preview-window=down:70%:wrap)
    fzf --border=rounded $layout "$@"
}

# Picks a subdirectory of the current one with fzf
_cd_pick() {
    print -rl -- *(-/N) |
        _cd_fzf --preview="eza -T --color=always --icons=always -L 1 {}"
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

# Bare cd opens the picker, cd -N and cd +N move down and up the stack (N defaults to 1)
# cd * and cd dir/* walk directories, cd ** and cd dir/** walk files too; the rest is builtin cd
cd() {
    if (( $# == 0 )); then
        local pick
        pick=$(_cd_pick) && [[ -n $pick ]] && builtin cd -- "$pick"
    elif [[ $# == 1 && $1 == -(<->|) ]]; then
        _cd_jump ${${1#-}:-1}
    elif [[ $# == 1 && $1 == +(<->|) ]]; then
        _cd_jump -${${1#+}:-1}
    elif [[ $# == 1 && $1 == (|*/)\*(|\*) ]]; then
        _cd_walk "${${(M)1%\*\*}:+1}" "${${1%\*}%\*}"
    else
        # noglob leaves patterns to this point, so a path that exists as typed is never globbed
        builtin cd "$@" 2> /dev/null || builtin cd ${~@}
    fi
}
alias cd='noglob cd'

# Every form of dirs shows this stack, since its numbers are the ones cd takes
dirs() {
    local i dist blue= reset=
    [[ -t 1 ]] && blue=$'\e[34m' reset=$'\e[0m'

    for i in {1..$#_cd_dirs}; do
        dist=$(( i - _cd_pos ))
        if (( i == _cd_pos )); then
            print -r -- "${blue}0  ${(Q)${(D)_cd_dirs[i]}}${reset}"
        else
            print -r -- "${dist#-}  ${(Q)${(D)_cd_dirs[i]}}"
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
        line="$dist  ${(Q)${(D)_cd_dirs[i]}}"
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
cw() {
    local dir
    dir=$("$GISTS/git_fuzzy.sh" worktree_switch "$@") && [[ -n $dir ]] && cd -- "$dir"
}

alias conf="cd $DOTFILES"
