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
export EDITOR=nvim
export GISTS="$HOME/.local/gists"       # path for gist scripts

# `typeset -U` keeps PATH deduplicated, so re-sourcing .zshrc is harmless
typeset -U path
path=("$HOME/.local/bin" $path)

# Initialise the system
source "$DOTFILES/zsh/init.zsh"
