# ---------------------------------------------------------------------------------------------
# DevEdit
#
# A lightweight ZSH script for quickly navigating and editing common project files without
# worrying about directory structure.
#
# DevEdit is Git-aware and provides shortcuts for frequently accessed, language-agnostic files
# such as:
#   - README*
#   - Makefile
#   - .gitignore
#   - .git/config
#   - entry-point files like main.*, index.*, init.*
#
# It also includes an interactive file picker ("vi") powered by fzf and bat, allowing fast,
# scoped searching and multi-file editing with preview support.
#
# Commands:
#   parent
#     cd into the project root.
#
#   vi
#     Lists all tracked and untracked (but not ignored) files in the project using fzf,
#     with syntax-highlighted previews via bat. Selected files are opened in $EDITOR.
#
#   vi .
#     Same as above, scoped to the current directory.
#
#   vi c .
#     Lists only *.c files in the current directory.
#
# The goal is to reduce mental overhead when navigating projects and allow you to stay focused
# on editing, not path-finding.
# ---------------------------------------------------------------------------------------------


# helper functions ---------------------------------------------------------------------------

# ensure we are inside a git repository
isGit() {
    if ! git rev-parse --is-inside-work-tree &>/dev/null; then
        echo -e "\e[31mError:\e[0m This action requires a git repository."
        return 1
    fi
}

# invoke $EDITOR, word-splitting it so values like "code --wait" work
runEditor() {
    if [[ -z "$EDITOR" ]]; then
        echo -e "\e[31mError:\e[0m \$EDITOR is not set."
        return 1
    fi
    ${=EDITOR} "$@"
}

# open file in $EDITOR if it exists
ve() {
    if [[ -f "$1" ]]; then
        runEditor "$1"
    else
        echo -e "\e[31mError:\e[0m File not found: $1"
        return 1
    fi
}

# cd to project root
parent() {
    isGit || return
    cd "$(git rev-parse --show-toplevel)" || return
}

# Vim Interactive ---------------------------------------------------------------------------

vi() {
    #
    # common variables ------------------

    local -a CONDITIONS=()
    local -a DIRS=()
    local -a FILES=()
    local -a EXTS=()
    local -a SPECS=()
    local ARG dir ext
    local term_width
    term_width=$(stty size 2>/dev/null | awk '{print $2}')
    term_width=${term_width:-${COLUMNS:-80}}

    # build conditions from arguments
    for ARG in "$@"; do
        if [[ "$ARG" == .* ]]; then
            DIRS+=("${ARG%/}/")
        else
            EXTS+=("$ARG")
            CONDITIONS+=(-iname "*.$ARG" -o)
        fi
    done


    #
    # git repository --------------------

    # Build pathspecs only when dirs or extensions were explicitly given.
    # No pathspec = all files in the repo (correct default for bare `vi`).
    if (( ${#DIRS[@]} > 0 )) || (( ${#EXTS[@]} > 0 )); then
        local -a build_dirs=("${DIRS[@]}")
        (( ${#build_dirs[@]} == 0 )) && build_dirs=("./")

        for dir in "${build_dirs[@]}"; do
            if (( ${#EXTS[@]} > 0 )); then
                for ext in "${EXTS[@]}"; do
                    SPECS+=(":(glob)${dir}**/*.${ext}")
                done
            else
                SPECS+=("${dir}")
            fi
        done
    fi

    # Capture git output and exit status separately; assigning inside `local`
    # would swallow the exit code.
    local git_output git_status
    if (( ${#SPECS[@]} > 0 )); then
        git_output=$(git ls-files --cached --others --exclude-standard -- "${SPECS[@]}" 2>/dev/null)
    else
        git_output=$(git ls-files --cached --others --exclude-standard 2>/dev/null)
    fi
    git_status=$?

    if (( git_status == 0 )); then
        FILES=("${(f)git_output}")
        FILES=("${FILES[@]:#}")
    else

    #
    # not git repository ----------------

        local -a FIND_ARGS=()

        (( ${#DIRS[@]} == 0 )) && DIRS=("./")

        # remove trailing -o
        if (( ${#CONDITIONS[@]} > 0 )) && [[ "${CONDITIONS[-1]}" == "-o" ]]; then
            CONDITIONS=("${CONDITIONS[@]:0:-1}")
        fi

        # base find arguments; BSD find takes one type per -type
        FIND_ARGS=(
            -maxdepth 1
            \( -type f -o -type l \)
            \( -size 0 -o -exec grep -Iq . {} \; \)
        )

        # add extension/name conditions if present
        if (( ${#CONDITIONS[@]} > 0 )); then
            FIND_ARGS+=( \( "${CONDITIONS[@]}" \) )
        fi

        # run find
        for dir in "${DIRS[@]}"; do
            FILES+=(
                ${(f)"$(find "$dir" "${FIND_ARGS[@]}" -print)"}
            )
        done

        # sanitise FILES, remove empty lines
        FILES=("${FILES[@]:#}")
    fi


    #
    # fzf search selection --------------

    # no results
    if (( ${#FILES[@]} == 0 )); then
        echo "no files found"
        return
    fi

    # use fzf to select files, displaying with bat
    local FILES_OPEN
    if [[ "$term_width" -lt 155 ]]; then
        FILES_OPEN=$(
            print -rl -- "${FILES[@]}" | sort | fzf -m \
                --preview-window=down:80%:wrap \
                --preview='echo -e "$(basename {})" && bat --color=always --number {}'
        )
    else
        FILES_OPEN=$(
            print -rl -- "${FILES[@]}" | sort | fzf -m \
                --preview-window=right:123:wrap \
                --preview='echo -e "$(basename {})" && bat --color=always --number {}'
        )
    fi


    #
    # open selected files ---------------

    if [[ -z "$FILES_OPEN" ]]; then
        echo "No files selected."
        return
    fi

    # split fzf output into a proper array to handle spaces in paths and get
    # an accurate file count
    local -a selected_files=("${(f)FILES_OPEN}")
    local file_count=${#selected_files[@]}

    # use vertical splits with a dynamic count
    # compute how many splits to open: min(file count, columns/100), at least 1
    local cols_per_100=$(( term_width / 100 ))
    (( cols_per_100 < 1 )) && cols_per_100=1

    local split_count
    if (( file_count <= cols_per_100 )); then
        split_count=$file_count
    else
        split_count=$cols_per_100
    fi

    if [[ -z "$EDITOR" ]]; then
        echo -e "\e[31mError:\e[0m \$EDITOR is not set."
        return 1
    fi

    # word-split $EDITOR so values like "nvim -u NONE" work
    local -a editor_cmd=(${=EDITOR})

    # -O<n> (vertical splits) requires a vim-family editor
    if [[ "${editor_cmd[1]:t}" != (vim|nvim|view|gvim|mvim) ]]; then
        echo -e "\e[31mError:\e[0m vi requires a vim-family \$EDITOR (got: ${editor_cmd[1]:t})."
        return 1
    fi

    # files that don't fit as columns open as splits under the first one
    local -a stack=()
    (( file_count > split_count )) && stack=(-c "1wincmd w | for i in range($split_count, argc() - 1) | execute 'belowright split' fnameescape(argv(i)) | endfor | 1wincmd w")

    "${editor_cmd[@]}" -O"$split_count" "${stack[@]}" "${selected_files[@]}"
}
