#- CONVENIENCE -------------------------------------------------------------------------------------
#- configs specific to wsl -------------------------------------------------------------------------

# List Files
alias l='eza -lag --color=always --group-directories-first --icons=always'
alias le="explorer.exe ."
alias ls='eza -g --icons=always'
alias la='eza -a --color=always --group-directories-first --icons=always'
alias tree='eza --long -T --group-directories-first --icons=always -L'
alias treg='eza --long -T --group-directories-first --icons=always --git-ignore --all -L '

# Easier Calls
winc() { cp -r $@ /mnt/d/LinShare/. }
winm() { mv $@ /mnt/d/LinShare/. }
winf() { cat $@ | clip.exe }
alias cat='bat -p -n'
alias cp='cp -r'
alias htop=btop
alias pse=powershell.exe
alias usbipd='powershell.exe usbipd'


#- Local Development -------------------------------------------------------------------------------

# NRF utils
nrfconnect() { /opt/nrf-desktop/nrfconnect --no-sandbox >/dev/null 2>&1 & disown %+; }
alias killnrfconnect='pkill -9 -f "/opt/nrf-desktop/nrfconnect" >/dev/null 2>&1 || true'

# a function rather than an alias, so cd and cl can move this shell
d() {
    local dir
    case $1 in
        cd)
            dir=$("$DOTFILES/zplugins/devenv.sh" cd) || return
            [[ -z $dir ]] || cd "$dir"
            ;;
        cl|claude)
            dir=$("$DOTFILES/zplugins/devenv.sh" claude) || return
            [[ -n $dir ]] || return 0
            shift
            # popd whatever claude exits with, so a crash still lands back here
            pushd "$dir" > /dev/null && { cl "$@"; popd > /dev/null }
            ;;
        *)
            "$DOTFILES/zplugins/devenv.sh" "$@"
            ;;
    esac
}
fpath+=("$DOTFILES/zplugins/completions")   # before compinit, which init.zsh runs later

# herdr only takes an agent's name once it has seen the agent start, so this retries
_claude_name_agent() {
    local name tries=30
    name=$(echo "$1" | tr '[:upper:]' '[:lower:]' | sed 's/[^a-z0-9_-]\{1,\}/-/g; s/^-*//; s/-*$//' | cut -c1-32)
    [[ $name =~ ^[a-z] ]] || return 0
    while (( tries-- )); do
        sleep 1
        "${HERDR_BIN_PATH:-herdr}" agent rename "$HERDR_PANE_ID" "$name" 2>&1 | grep -q '"agent_not_found"' || return 0
    done
}

# cl [name] [args] runs claude with the herdr pane and agent named after name, or the repository without one
# a bare first word is always the name, so a prompt or subcommand needs a name or -- before it
cl() {
    local name
    [[ $1 == -* ]] || { name=$1; (( $# )) && shift }
    [[ -n $HERDR_PANE_ID ]] || { command claude "$@"; return; }
    [[ -n $name ]] || name=${${$(git rev-parse --show-toplevel 2>/dev/null):-$PWD}:t}
    local namer ret
    "${HERDR_BIN_PATH:-herdr}" pane rename "$HERDR_PANE_ID" "$name" > /dev/null 2>&1
    _claude_name_agent "$name" > /dev/null 2>&1 < /dev/null &!
    namer=$!
    command claude "$@"
    ret=$?
    kill $namer 2> /dev/null
    "${HERDR_BIN_PATH:-herdr}" pane rename "$HERDR_PANE_ID" --clear > /dev/null 2>&1
    return $ret
}


#- Telemetry ---------------------------------------------------------------------------------------

# tmux-telemetry sets TELEMETRY_HOME; this adds its prompt hook and the telemetry command
[[ -n $TELEMETRY_HOME ]] && source "$TELEMETRY_HOME/telemetry.zsh"


#- System Packages ---------------------------------------------------------------------------------

alias pkga='sudo apt install --no-install-recommends'
alias pkgr='sudo apt purge'
alias pkgx='sudo apt autoclean; sudo apt autoremove'
alias pkgl='dpkg -l | fzf -e'
pkgs() { apt-cache search $1 | fzf -e }

alias update='
    unset update_stopped
    sudo echo
    figlet "System Packages"
    sudo apt update -y
    sudo apt upgrade -y
    sudo apt --fix-broken install -y > /dev/null
    echo

    figlet "Repos Pull"
    echo -e "\nDotfiles\n========"
    pushd $DOTFILES > /dev/null && {
        echo -e "Work Setup\n----------"
        git pull --autostash
        pushd generic > /dev/null && () {
            echo -e "\nGeneric\n-------"
            local dirty=$(git status --porcelain --untracked-files=no)
            [[ -n $dirty ]] && git stash push -q -m "update: generic"
            if ! { git switch main && git pull && git switch "chore/work-system" &&
                    git rebase main && { [[ -z $dirty ]] || git stash pop -q; }; }; then
                update_stopped="generic stopped before it was up to date, sort it out there${dirty:+; your changes are kept in the stash as \"update: generic\"}"
            fi
            popd > /dev/null
        }
        popd > /dev/null
    }
    echo -e "\nGists\n====="
    pushd $GISTS > /dev/null && { git pull; popd > /dev/null }
    echo

    figlet "Plugins"
    echo -e "\nVim\n==="
    vim --headless +"lua vim.pack.update()" +"wq" +qa
    echo -e "\nHerdr\n====="
    pushd ~/.local/share/herdr-index > /dev/null && {
        git pull
        herdr plugin unlink karnull.herdr-index
        herdr plugin link ~/.local/share/herdr-index
        popd > /dev/null
    }
    echo -e "\n"

    figlet "UV tools"
    uv tool upgrade --all
    echo

    figlet "System Cleanup"
    sudo apt autoremove --purge
    sudo apt clean

    if [[ -n $update_stopped ]]; then
        echo -e "\n$update_stopped\nherdr and the shell are not reloaded until it is sorted"
    else
        hupdate
        zupdate
    fi
    unset update_stopped
'
