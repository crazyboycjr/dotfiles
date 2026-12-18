# Read by every zsh, `ssh host cmd` and scripts included, so PATH lives here.
# Keep it quiet and quick.
typeset -U path
path=($HOME/.nix-profile/bin $path $HOME/Developing/go/bin $HOME/Developing/rdma-core/build/bin)
# Make the bundled Codex CLI available over SSH after the system tools.
if [[ -x /usr/lib/chatgpt/resources/codex ]]; then
    path+=(/usr/lib/chatgpt/resources)
fi
. "$HOME/.cargo/env"
