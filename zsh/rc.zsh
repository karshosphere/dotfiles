#
#-------------------------------------------------------------------------------
#            _
#    _______| |__  _ __ ___
#   |_  / __| '_ \| '__/ __|
#  _ / /\__ | | | | | | (__
# (_/___|___|_| |_|_|  \___|
#-------------------------------------------------------------------------------
#-------------------------------------------------------------------------------

# System specific configs
export DOTFILES="${${(%):-%N}:A:h:h}"   # path for system configs
export EDITOR=/opt/nvim-linux-x86_64/bin/nvim
export GISTS="$HOME/.local/gists"       # path for gist scripts
[[ ":$PATH:" != *":$HOME/.local/bin:"* ]] && PATH="$HOME/.local/bin:$PATH"

# nrfutil autocomplete
# [[ -r "${HOME}/.nrfutil/share/nrfutil-completion/scripts/zsh/setup.zsh" ]] && \
#    . "${HOME}/.nrfutil/share/nrfutil-completion/scripts/zsh/setup.zsh"

# Every new terminal opens in herdr's Internal session; leaving herdr falls back to this shell
if [[ -o interactive && -z $HERDR_PANE_ID && -z $NVIM && $TERM_PROGRAM != vscode ]] \
        && (( $+commands[herdr] )); then
    herdr --session Internal
fi

# Initialise the system
source "$DOTFILES/zsh/init.zsh"

