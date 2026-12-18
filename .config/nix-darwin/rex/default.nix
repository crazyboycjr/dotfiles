{ config, lib, ... }:
let
  user = config.system.primaryUser;
  home = "/Users/${user}";
in
{
  # Rex appearance (the Workspace.* settings from Rex > Settings)
  system.defaults.CustomUserPreferences."com.superlogical.rex" = {
    "Workspace.activePaneBorderColor" = "accent";
    "Workspace.activityGrouping" = "priority";
    "Workspace.appearance" = "light";
    "Workspace.cursorShadersEnabled" = false;
    "Workspace.darkUsesExtendedThemePalette" = true;
    "Workspace.focusFollowsMouse" = true;
    "Workspace.inactivePaneFadeMode" = "both";
    "Workspace.interfaceStyle" = "modern";
    "Workspace.lightThemeID" = "merino-light";
    "Workspace.paneDensity" = "comfortable";
    "Workspace.showsActivePaneBorder" = true;
    "Workspace.sidebarPosition" = "left";
    "Workspace.sidebarShowsActivity" = false;
    "Workspace.sidebarTextPointSize" = 13.0;
    "Workspace.tabBarEdge" = "bottom";
    "Workspace.tabIconTintMode" = "off";
    "Workspace.tabStyle" = "vertical";
    "Workspace.terminalFontName" = "Menlo";
    "Workspace.terminalFontPointSize" = 12.0;
    "Workspace.terminalImproveTextContrast" = true;
    "Workspace.terminalSelectionRoundedCorners" = true;
    "Workspace.terminalUseThemePalette" = false;
    "Workspace.terminalUsesDisplayP3" = false;
    # Undo Close: the Settings slider stops at 5m; the server caps holds at 600 s.
    "Workspace.undoCloseSeconds" = 600;
    "Workspace.usesPaneGlass" = true;
    "Workspace.usesStandardInactiveWindowPaneStyles" = true;
  };

  # Rex config from this folder, linked into ~/.config/rex. Only the files are links, so Rex
  # can still add themes to its themes directory. A differing regular file is kept as .bak.
  system.activationScripts.postActivation.text =
    let
      rexFiles = {
        "init.lua" = ./init.lua;
      };
      link = rel: src: ''
        dst="${home}/.config/rex/${rel}"
        sudo -u ${user} mkdir -p "$(dirname "$dst")"
        if [ -f "$dst" ] && [ ! -L "$dst" ] && ! cmp -s "$dst" "${src}"; then
          sudo -u ${user} mv "$dst" "$dst.bak"
        fi
        sudo -u ${user} ln -sfn "${src}" "$dst"
      '';
    in
    ''
      echo "linking Rex config into ~/.config/rex..." >&2
      ${lib.concatStrings (lib.mapAttrsToList link rexFiles)}
      sudo -u ${user} -H ${home}/.local/bin/rex --autostart=false config reload >/dev/null || true
    '';
}
