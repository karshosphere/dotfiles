#- DEVELOPMENT -------------------------------------------------------------------------------------
#- shortcuts for common dev actions ----------------------------------------------------------------

# Vim Shortcuts ------------------------------------------------------------------------------------

v() {
    local n=$(( $(stty size | awk '{print $2}') / 100 ))
    (( n < 1 )) && n=1
    (( ${FILE_COUNT:-$#} < n )) && n=${FILE_COUNT:-$#}

    # Files beyond the columns stack under the first one
    local -a stack=()
    (( $# > n )) && stack=(-c "1wincmd w | for i in range($n, argc() - 1) | execute 'belowright split' fnameescape(argv(i)) | endfor | 1wincmd w")
    "$EDITOR" -O"$n" "${stack[@]}" -- "$@"
}

alias sv="sudo $EDITOR"
alias vim=$EDITOR
alias vic='vi ./src c h'


# Hack Scripts -------------------------------------------------------------------------------------

alias figlet='figlet -w $(tput cols)'
alias c='clear -x'

# bare g is the short status, anything after it goes to git
g() {
    if (( $# )); then
        git "$@"
    else
        git status -s --show-stash --ignore-submodule 2> /dev/null
    fi
}

alias pins='
    pushd "$(git rev-parse --show-toplevel 2>/dev/null || pwd)/main/include" > /dev/null 2>&1;
    rg --no-line-number "\#define.*_PIN\s+";
    popd > /dev/null 2>&1;
'

cupdate() {
    local answers_file
    answers_file=$(find . -type f -iname ".copier-*-answers.yml" | fzf)
    if [[ -z $answers_file ]]; then
        echo "No answers file selected."
        return 1
    fi

    dir=$(dirname "$answers_file")
    file_name=$(basename "$answers_file")

    echo -e "\033[36m! Updating project in directory: \033[33m$dir\033[0m"

    pushd "$dir" > /dev/null || return 1
    copier update --trust --defaults --answers-file "$file_name"
    popd > /dev/null || return 1
}

alias ctags='ctags --recurse=yes --tag-relative=yes --exclude=.git --extras=+q -f ./.tags'

rmspace() {
    local -a files=( ${(0)"$(rg --files-with-matches --null '[ \t]+$' 2>/dev/null)"} )
    files=( ${files:#} )

    (( $#files )) || { print -r -- 'no changes'; return 0 }

    local f tmp
    for f in $files; do
        tmp=$(mktemp "${TMPDIR:-/tmp}/rmspace.XXXXXX") || return 1
        # [[:blank:]] is space+tab only, so CRLF line endings survive.
        sed 's/[[:blank:]]*$//' "$f" > "$tmp" &&
            cat "$tmp" > "$f"   # keeps the original inode, mode and owner
        rm -f "$tmp"
    done

    print -r -- "cleaned up $#files file(s)"
}
