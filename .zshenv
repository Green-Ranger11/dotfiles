# Bootstrap: point zsh at the XDG config. Without this zsh looks for ~/.zshrc,
# finds none, and runs zsh-newuser-install on every new shell.
export ZDOTDIR="${XDG_CONFIG_HOME:-$HOME/.config}/zsh"
