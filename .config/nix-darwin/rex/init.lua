-- Rex config, linked into ~/.config/rex by darwin-rebuild switch.
-- Only on the Mac: on Linux, xmonad owns most of these keys.

-- Shift+Return sends "\n" (ctrl+j), as in Alacritty
rex.bind("shift+enter", "pane.send_key", { key = "ctrl+j" })
-- cmd+enter acts as a plain Enter instead of reaching the shell as an escape sequence
rex.bind("cmd+enter", "pane.send_key", { key = "enter" })

-- Alacritty's SpawnNewInstance and ToggleFullscreen
rex.bind("ctrl+shift+n", "client.window.new")
rex.bind("f11", "client.window.fullscreen.toggle")

-- xmonad-style: cmd+j/k cycle panes in the tab, cmd+f zooms the focused pane and back
rex.bind("cmd+j", "pane.focus_next")
rex.bind("cmd+k", "pane.focus_previous")
rex.bind("cmd+f", "pane.zoom")
-- shift+cmd+j/k cycle tabs
rex.bind("shift+cmd+j", "client.tab.next")
rex.bind("shift+cmd+k", "client.tab.previous")
-- the defaults those keys displaced
rex.bind("alt+cmd+k", "session.switch")
rex.bind("shift+cmd+f", "client.find.open")

-- xmonad-style: shift+cmd+enter opens a terminal pane, shift+cmd+c closes it, cmd+h/l resize
rex.bind("shift+cmd+enter", "pane.split.auto")
rex.bind("shift+cmd+c", "pane.close")
rex.bind("cmd+h", "pane.resize", { direction = "left" })
rex.bind("cmd+l", "pane.resize", { direction = "right" })

-- Alacritty's ToggleViMode on shift+cmd+space. Copy mode has j/k, /, n, ctrl+u/d,
-- pageup/pagedown; esc or q leaves.
rex.bind("shift+cmd+space", "pane.copy_mode.enter")
