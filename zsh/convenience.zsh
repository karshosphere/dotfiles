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
nrfconnect() { /opt/nrf-destop/nrfconnect --no-sandbox >/dev/null 2>&1 & disown %+; }
alias killnrfconnect='pkill -9 -f "/opt/nrf-desktop/nrfconnect" >/dev/null 2>&1 || true'

alias d=$DOTFILES/zplugins/devenv.sh
fpath+=("$DOTFILES/zplugins/completions")   # before compinit, which init.zsh runs later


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
    sudo echo
    figlet "System Packages"
    sudo apt update -y
    sudo apt upgrade -y
    sudo apt --fix-broken install -y > /dev/null 2>&1
    echo

    figlet "Repos Pull"
	echo -e "\nDotfiles\n========"
    pushd $DOTFILES > /dev/null && {
		echo -e "Work Setup\n----------"
        git pull
        pushd generic > /dev/null && {
			echo -e "\nGeneric\n-------"
            git switch main
            git pull
            git switch "chore/work-system"
            git rebase main
            popd > /dev/null
        }
        popd > /dev/null
    }
	echo -e "\nGists\n====="
    pushd $GISTS > /dev/null && { git pull; popd > /dev/null }
    echo

    figlet "Vim Plugins"
    vim --headless +"lua vim.pack.update()" +"wq" +qa
    echo -e "\n"

    figlet "UV tools"
    uv tool upgrade --all
    echo

    figlet "System Cleanup"
    sudo apt autoremove --purge
    sudo apt clean
    sudo rm -rf /var/cache/apt/archives/partial/*(N) 2 > /dev/null
'
