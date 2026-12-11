#- CONVENIENCE -------------------------------------------------------------------------------------
#- configs specific to macos -----------------------------------------------------------------------

# List Files
alias l='eza -lag --color=always --group-directories-first --icons=always'
alias ls='eza -g --icons=always'
alias la='eza -a --color=always --group-directories-first --icons=always'
alias tree='eza -T --group-directories-first --icons=always -L'
alias treg='eza -T --group-directories-first --icons=always --git-ignore -L'

# Easier Calls
alias cn='bat -n'        # cat with line numbers -- plain `c` is clear -x
alias cat='bat -pp'
alias htop=btop
alias ntop='sudo bandwhich'

#- System Packages ---------------------------------------------------------------------------------

alias pkga='sudo apt install -y --no-install-recommends'
alias pkgr='sudo apt purge -y --autoremove'
alias pkgs='apt search'
alias pkgl='apt list --installed'
alias pkgi='apt show'
alias pkgx='sudo apt autoremove -y; sudo apt autoclean'

alias update='
    unset update_stopped;
    sudo figlet "System Packages";
    sudo apt update;
    sudo apt upgrade -y;

    figlet "Karnull Approved";
    echo -e "\nDotfiles\n========";
    pushd ~/.config/dotfiles > /dev/null && {
        git pull --autostash;
        pushd generic > /dev/null && () {
            local dirty=$(git status --porcelain --untracked-files=no);
            [[ -n $dirty ]] && git stash push -q -m "update: generic";
            git switch main;
            git pull;
            git switch "chore/cloud-updates";
            if ! { git rebase main && { [[ -z $dirty ]] || git stash pop -q; }; }; then
                update_stopped="generic stopped on a merge conflict, sort it out there${dirty:+; your changes are kept in the stash as \"update: generic\"}";
            fi;
            popd > /dev/null;
        };
        popd > /dev/null;
    };
    echo -e "\nGists\n=====";
    pushd $GISTS > /dev/null && { git pull; popd > /dev/null; };
    echo -e "\nUplink\n======";
    pushd ~/Services/uplink > /dev/null && { git pull; make restart; popd > /dev/null; };
    echo -e "\nAgent-Base\n==========";
    pushd ~/Services/agent-base > /dev/null && { git pull; popd > /dev/null; };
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
    sudo apt autoremove -y;
    sudo apt autoclean;

    if [[ -n $update_stopped ]]; then
        echo -e "\n$update_stopped\nherdr and the shell are not reloaded until it is sorted";
    else
        hupdate;
        zupdate;
    fi;
    unset update_stopped
'

#- Containers --------------------------------------------------------------------------------------

# A script cannot cd its caller, so d cd prints the path and this goes there
d() {
    local devenv=~/Services/agent-base/devenv.sh
    if [[ $1 == cd ]]; then
        local dir
        dir=$("$devenv" "$@") && [[ -n $dir ]] && cd -- "$dir"
    else
        "$devenv" "$@"
    fi
}

# before compinit, which runs later in the deferred queue; _d only loads on the first d<Tab>
(( ${fpath[(Ie)$DOTFILES/zplugins/completions]} )) || fpath+=("$DOTFILES/zplugins/completions")
