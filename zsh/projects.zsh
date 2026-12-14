#- DEVELOPMENT -----------------------------------------------------------------
#- shortcuts for common dev actions --------------------------------------------

#- Project Management ----------------------------------------------------------

# Create new project
pinit() {
    if (( $# < 2 )); then
        echo "usage: pinit <language> <project name>" >&2
        return 1
    fi

    local language="$1"
    shift

    local project_name="$*"

    case "$language" in
        py | python)
            template_link="git@github.com:karnull/template-python.git"
            ;;

        *)
            template_link="git@github.com:karnull/template-generic.git"
            ;;
    esac

    copier copy "$template_link" "./$project_name" --trust || return

    local camel="${${(C)project_name}// /}"
    mv "./$project_name" "./$camel"
    cd "./$camel"
}


#- Benches ---------------------------------------------------------------------

# Path for project_initialise script
PLAYGROUND="$HOME/.local/Playground"


# Clone a bench template into the Playground the first time it is needed
bench_template() {
    local template="$PLAYGROUND/template-$1"
    [[ -d "$template" ]] && return

    mkdir -p "$PLAYGROUND" || return 1
    git clone "git@github.com:karnull/template-$1.git" "$template"
}


# Create or navigate bench directories
bench() {
    # Operate from current directory if first arg is '.', else from playground
    if [[ "$1" == "." ]]; then
        shift
    else
        mkdir -p "$PLAYGROUND" && cd "$PLAYGROUND" || return
    fi

    # Numeric argument → jump to existing bench
    if [[ "$1" =~ ^[0-9]+$ ]]; then
        local target="./bench$1"
        if [[ -d "$target" ]]; then
            cd "$target" || return
            return
        else
            echo "Directory $target does not exist."
            return 1
        fi
    fi

    # Find highest existing bench index
    local highest
    highest=$(
        find . -maxdepth 1 -type d -name "bench*" |
        grep -o '[0-9]*$' |
        sort -n |
        tail -1
    )

    [[ -z "$highest" ]] && highest=0
    local next=$((highest + 1))

    if [[ -n "$1" ]]; then
        local template
        case "$1" in
            py|python) template=python ;;
            *)         template=generic ;;
        esac

        bench_template "$template" || return
        copier copy "$PLAYGROUND/template-$template" "./bench$next" --trust || return
    else
        mkdir "./bench$next"
    fi

    cd "./bench$next/" || return
}


# Clear all bench directories
benchcl() {
    local BENCHES
    if [[ "$1" == "." ]]; then
        BENCHES="$PWD"
    else
        BENCHES="$PLAYGROUND"
    fi

    local -a benches=( "$BENCHES"/bench<->(N/) )
    if (( ! $#benches )); then
        echo "No benches to clear"
        return
    fi

    [[ "$PWD/" == "$BENCHES"/bench<->/* ]] && cd ~

    echo "Clearing benches:"
    printf '  %s\n' "${benches[@]}"
    rm -rf -- "${benches[@]}"
}
