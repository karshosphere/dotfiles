#- CONVENIENCE -------------------------------------------------------------------------------------
#- configs specific to macos -----------------------------------------------------------------------

# List Files
alias l='eza -lag --color=always --group-directories-first --icons=always'
alias ls='eza -g --icons=always'
alias la='eza -a --color=always --group-directories-first --icons=always'
alias tree='eza -T --group-directories-first --icons=always -L'
alias treg='eza -T --group-directories-first --icons=always --git-ignore -L'

# Easier Calls
alias cat='bat -pp'
alias htop=btop
alias ntop='sudo bandwhich'
alias systemctl="brew services"


# mise actions (local development)
eval "$(mise activate zsh)"

# Open files with set default application; cancelling the picker opens the folder
of() {
    local dir="${1:-.}"

    open "$dir/$(
        find "$dir/" -maxdepth 1 -type f | \
            grep -o -E "[^/]*$" | \
            sort | \
            fzf --height=40% --border=rounded
    )"
}

# Fixed Path
i() { bat -n ~/Projects/.Info/$1 }
alias vols="cd /Volumes/*"

# Keyboard Remaps
fixkeyboard() {
    hidutil property --set '{"UserKeyMapping":[{"HIDKeyboardModifierMappingSrc":0x700000039,"HIDKeyboardModifierMappingDst":0x700000029 },{ "HIDKeyboardModifierMappingSrc":0x700000029,"HIDKeyboardModifierMappingDst":0x700000035 }] }'
}


#- System Packages ---------------------------------------------------------------------------------

alias pkga='brew install'
alias pkgr='mo uninstall'
alias pkgs='brew search'
alias pkgl='brew list'
alias pkgi='brew info'
alias pkgx='brew cleanup --prune=all; mo clean; mo installer'

alias update='
    unset update_stopped;
    figlet "System Packages";
    brew update;
    brew upgrade;

    echo;
    figlet "Repos Pull";
    echo -e "\nDotfiles\n========";
    pushd $DOTFILES > /dev/null && {
        git pull --autostash;
        pushd generic > /dev/null && () {
            local dirty=$(git status --porcelain --untracked-files=no);
            [[ -n $dirty ]] && git stash push -q -m "update: generic";
            if ! { git switch main && git pull && git switch "chore/mac-updates" &&
                    git rebase main && { [[ -z $dirty ]] || git stash pop -q; }; }; then
                update_stopped="generic stopped before it was up to date, sort it out there${dirty:+; your changes are kept in the stash as \"update: generic\"}";
            fi;
            popd > /dev/null;
        };
        popd > /dev/null;
    };
    echo -e "\nGists\n=====";
    pushd $GISTS > /dev/null && { git pull; popd > /dev/null; };
    echo;

    figlet "Plugins";
    echo -e "\nVim\n===";
    $EDITOR --headless +"lua vim.pack.update()" +"wq" +qa;
    echo -e "\nHerdr\n=====";
    pushd ~/.local/share/herdr-index > /dev/null && {
        git pull;
        herdr plugin unlink karnull.herdr-index;
        herdr plugin link ~/.local/share/herdr-index;
        popd > /dev/null;
    };
    echo;

    figlet "System Cleanup";
    brew cleanup --prune=all;
    brew autoremove;

    if [[ -n $update_stopped ]]; then
        echo -e "\n$update_stopped\nherdr and the shell are not reloaded until it is sorted";
    else
        hupdate;
        zupdate;
    fi;
    unset update_stopped
'
