#!/bin/sh

# ctrl+h/j/k/l go to Neovim when it is in front, so it moves between its own
# splits first and calls back to herdr from its edge
herdr=${HERDR_BIN_PATH:-herdr}
pane=$HERDR_ACTIVE_PANE_ID

case $1 in
    left)  key=ctrl+h ;;
    down)  key=ctrl+j ;;
    up)    key=ctrl+k ;;
    right) key=ctrl+l ;;
    *)     exit 1 ;;
esac

case $("$herdr" pane process-info --pane "$pane") in
    *'"name":"nvim"'*) owner=nvim ;;
    *'"name":"fzf"'*)  owner=fzf ;;
    *)                 owner= ;;
esac

# fzf binds ctrl+j/k to down and up its list
case $owner:$1 in
    nvim:* | fzf:down | fzf:up)
        "$herdr" pane send-keys "$pane" "$key" ;;
    *)
        "$herdr" pane focus --direction "$1" --pane "$pane" ;;
esac
