#!/bin/sh

# Labels each named tab with its position, so tabs stay numbered as they open,
# close and move; unnamed tabs already show their live number
herdr=${HERDR_BIN_PATH:-herdr}

# events name their workspace, so only that one is renumbered; startup does all
case $HERDR_PLUGIN_EVENT_JSON in
    *'"workspace_id":"'*)
        workspace=${HERDR_PLUGIN_EVENT_JSON#*\"workspace_id\":\"}
        workspace=${workspace%%\"*}
        ;;
esac

"$herdr" tab list ${workspace:+--workspace "$workspace"} | awk '
    function renumber(   name, numbered) {
        position[ws]++
        if (label ~ /^[0-9]+$/) return
        name = label
        sub(/^[0-9]+ /, "", name)
        numbered = position[ws] " " name
        if (numbered != label) print tab "\t" numbered
    }
    {
        for (i = 1; i <= length($0); i++) {
            c = substr($0, i, 1)
            if (c == "{") {
                tab = ""
            } else if (c == "}" && tab != "") {
                renumber()
                tab = ""
            } else if (c == "\"") {
                str = ""
                for (i++; (c = substr($0, i, 1)) != "\""; i++) {
                    if (c == "\\") c = substr($0, ++i, 1)
                    str = str c
                }
                if (substr($0, i + 1, 1) == ":") key = str
                else if (key == "tab_id") tab = str
                else if (key == "workspace_id") ws = str
                else if (key == "label") label = str
            }
        }
    }
' | while IFS='	' read -r tab label; do
    "$herdr" tab rename "$tab" "$label" > /dev/null
done
