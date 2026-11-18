# Read by every zsh, `ssh host cmd` and scripts included, so PATH and the
# toolchain variables live here. Keep it quiet and quick.
typeset -U path
path=($HOME/.nix-profile/bin $path $HOME/Developing/go/bin $HOME/Developing/rdma-core/build/bin)
export GOPATH=$HOME/Developing/go
. "$HOME/.cargo/env"
. $HOME/export-esp.sh
