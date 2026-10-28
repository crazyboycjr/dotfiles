#!/bin/sh
# Builds innocn-color.rs with rust-script and installs the binary into the app bundle.
# Run it after editing the source; the app itself never compiles anything.
set -e
export PATH="$HOME/.cargo/bin:$PATH"
dir=$(cd "$(dirname "$0")" && pwd)
app="$HOME/Applications/INNOCN Color.app"
bin=$(rust-script "$dir/innocn-color.rs" binary-path)
ln -f "$bin" "$app/Contents/MacOS/INNOCN Color"
/System/Library/Frameworks/CoreServices.framework/Frameworks/LaunchServices.framework/Support/lsregister -f "$app" >/dev/null
echo "installed $(/usr/bin/stat -f %z "$app/Contents/MacOS/INNOCN Color") bytes into $app"
