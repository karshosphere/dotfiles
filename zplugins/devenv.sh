#!/usr/bin/env bash

# Wrapper around docker commands to standardise devcontainer development
# devcontainer-cli isn't a dependency

ACTION=$1
shift

PROJECTS=${DEVENV_PROJECTS:-$HOME/Projects}

# cd to project root if inside git repo
if git rev-parse --is-inside-work-tree >/dev/null 2>&1; then
    cd "$(git rev-parse --show-toplevel)"
fi


#-------------------------------------------------------------------------------
# default behaviour (no args)

if [ -z "$ACTION" ]; then
    exec lazydocker
fi

show_help() {
cat <<'EOF'
Usage: d [action] [args...]

Actions:
  up              start devcontainer, or create one from the project image
  down            stop devcontainer
  restart         restart devcontainer
  delete          delete devcontainer
  exec <CMD>      run CMD in devcontainer
  run [ARGS]      run ./run.sh ARGS in devcontainer
  connect         open shell in devcontainer
  list            list running containers, with short image hashes
  clean           remove devcontainers whose project folder is gone
  prune           remove unused networks, volumes, build cache and images
  cd              pick a folder in ~/Projects and cd into it
  claude|cl [NAME] [ARGS]
                  pick a folder in ~/Projects and run claude there, NAME
                  labelling the herdr pane (default: the repository name);
                  a prompt or subcommand needs NAME or -- before it

Default:
  <no action>     open lazydocker

Notes:
  - runs from git repo root if present
  - cd and claude need the d shell function, as a script cannot change
    its caller's directory
EOF
}

#-------------------------------------------------------------------------------
# helper function

get_compose_file() {
    local file
    for file in .devcontainer/{compose,docker-compose}.{yaml,yml}; do
        if [ -f "$file" ]; then
            echo "$file"
            return 0
        fi
    done
    return 1
}

get_container_name() {
    local -n _out=$1
    local file result

    # only the top-level name: is the project, services have their own
    if file=$(get_compose_file); then
        result=$(sed -n "s/^name:[[:space:]]*['\"]\{0,1\}\([^'\" #]*\).*/\1/p" "$file" | head -n 1)
        if [ -n "$result" ]; then
            _out="$result"
            return 0
        fi
    fi

    _out="${PWD##*/}"
}

get_project_name() {
    local main_worktree
    main_worktree=$(git worktree list --porcelain 2>/dev/null | sed -n '1s/^worktree //p')
    basename "${main_worktree:-$PWD}"
}

# VS Code tags its images vsc-<folder>-<hash>[-features]-uid, folder lowercased
find_project_image() {
    local project
    project=$(get_project_name | tr '[:upper:]' '[:lower:]' | tr -cd 'a-z0-9._-')
    project=${project//./\\.}

    docker image ls --format '{{.Repository}}' \
        | grep -E -m 1 "^vsc-${project}-[0-9a-f]{16,}(-features)?-uid$"
}

create_container() {
    local mounts=(-v "$PWD:/workspaces/${PWD##*/}")
    local git_dir
    git_dir=$(git rev-parse --path-format=absolute --git-common-dir 2>/dev/null)

    # a worktree's .git file points at the main repo by absolute path
    if [ -n "$git_dir" ] && [ "$git_dir" != "$PWD/.git" ]; then
        mounts+=(-v "$git_dir:$git_dir")
    fi

    docker run -d --init --name "$1" \
        "${mounts[@]}" \
        -w "/workspaces/${PWD##*/}" \
        --label "devcontainer.local_folder=$PWD" \
        --label "devcontainer.config_file=$PWD/.devcontainer/devcontainer.json" \
        --entrypoint sleep "$2" infinity
}

start_container() {
    if docker container inspect "$1" >/dev/null 2>&1; then
        docker start "$1"
        return
    fi

    echo -e "\033[33m! No existing container with the name $1\033[0m"

    local image
    if ! get_compose_file >/dev/null && image=$(find_project_image); then
        echo -e "\033[34m! Creating it from the image $image\033[0m"
        create_container "$1" "$image"
    else
        echo -e "\033[34m! Starting visual studio code to build\033[0m"
        code .
    fi
}

# shortens image hashes to abc...xyz, and aligns in awk so column isn't needed
list_containers() {
    {
        printf 'NAMES\tIMAGE\tSTATUS\tPORTS\n'
        docker container list --format '{{.Names}}\t{{.Image}}\t{{.Status}}\t{{.Ports}}'
    } | sed -E 's/^([^\t]*\t[^\t]*-[0-9a-f]{3})[0-9a-f]{10,}([0-9a-f]{3})/\1...\2/' \
      | awk -F'\t' '
        {
            for (i = 1; i <= NF; i++) {
                cell[NR, i] = $i
                if (length($i) > width[i]) width[i] = length($i)
            }
            if (NF > cols) cols = NF
        }
        END {
            for (r = 1; r <= NR; r++) {
                line = ""
                for (i = 1; i < cols; i++) line = line sprintf("%-" width[i] + 3 "s", cell[r, i])
                line = line cell[r, cols]
                sub(/ +$/, "", line)
                print line
            }
        }'
}

# containers d up or VS Code made carry the folder they were made for
clean_containers() {
    local name folder answer stale=()

    while IFS=$'\t' read -r name folder; do
        [[ "$name" == *-devcontainer && "$folder" == /* && ! -d "$folder" ]] &&
            stale+=("$name")
    done < <(docker ps -a --filter label=devcontainer.local_folder \
        --format '{{.Names}}\t{{.Label "devcontainer.local_folder"}}')

    if (( ${#stale[@]} == 0 )); then
        echo -e "\033[32mNothing to clean\033[0m"
        return 0
    fi

    printf '%s\n' "${stale[@]}"
    read -r -p "Remove these containers? [y/N] " answer
    [[ "$answer" == [yY]* ]] || return 1
    docker rm -f "${stale[@]}"
}

# images are kept while any container, running or stopped, was made from them
prune_docker() {
    local answer
    read -r -p "Remove unused networks, volumes, build cache and images? [y/N] " answer
    [[ "$answer" == [yY]* ]] || return 1
    docker network prune -f &&
        docker volume prune -f &&
        docker builder prune -f &&
        docker image prune -a -f
}

# prints the picked folder for the d shell function, which does the cd
pick_project() {
    local dir
    dir=$(find "$PROJECTS" -mindepth 1 -maxdepth 1 -type d ! -name '.*' -printf '%f\n' | sort \
        | fzf --height=40% --border=rounded --prompt="$1 > " --preview-window=right:65% \
            --preview "ls -A1 --color=always --group-directories-first $(printf '%q' "$PROJECTS")/{}") \
        || return 0
    echo "$PROJECTS/$dir"
}

exec_in_container() {
    local flags=(-i)
    [ -t 0 ] && [ -t 1 ] && flags+=(-t)

    get_container_name CONTAINER
    docker exec "${flags[@]}" -w "/workspaces/`basename "$PWD"/`" "$CONTAINER-devcontainer" sh -c "$1"
}


#-------------------------------------------------------------------------------
# special commands

case "$ACTION" in
    start|up)
        get_container_name CONTAINER
        start_container "$CONTAINER-devcontainer"
        ;;

    stop|down)
        get_container_name CONTAINER
        docker stop "$CONTAINER-devcontainer"
        ;;

    restart)
        get_container_name CONTAINER
        docker stop "$CONTAINER-devcontainer" &&
            start_container "$CONTAINER-devcontainer"
        ;;

    delete|rm)
        get_container_name CONTAINER
        docker rm -f "$CONTAINER-devcontainer"
        ;;

    exec)
        if [ -z "$1" ]; then
            echo -e "\033[31mError: no command provided\033[0m"
            exit 1
        fi
        # one argument is a shell string, so pipes and && still work; several are quoted word by word
        if (( $# == 1 )); then
            exec_in_container "$1"
        else
            exec_in_container "$(printf '%q ' "$@")"
        fi
        ;;

    run)
        COMMAND="./run.sh"
        (( $# )) && COMMAND+=" $(printf '%q ' "$@")"
        exec_in_container "$COMMAND"
        ;;

    connect)
        get_container_name CONTAINER
        docker exec -ti -w "/workspaces/${PWD##*/}" "$CONTAINER-devcontainer" \
            sh -c 'command -v bash > /dev/null && exec bash || exec sh'
        ;;

    list|ls)
        list_containers
        ;;

    clean)
        clean_containers
        ;;

    prune)
        prune_docker
        ;;

    cd|claude|cl)
        pick_project "$ACTION"
        ;;

    --help|-h|help)
        show_help
        ;;

    *)
        echo -e "\033[31mUnknown action: $ACTION\033[0m"
        exit 1
        ;;
esac
