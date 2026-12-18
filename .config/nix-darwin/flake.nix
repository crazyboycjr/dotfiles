{
  description = "Example nix-darwin system flake";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixpkgs-unstable";
    nix-darwin.url = "github:nix-darwin/nix-darwin/master";
    nix-darwin.inputs.nixpkgs.follows = "nixpkgs";
    # a local repo: after committing there, `nix flake update innocn-color --flake ~/.config/nix-darwin`
    innocn-color.url = "git+file:///Users/cjr/Developing/innocn-color";
    innocn-color.inputs.nixpkgs.follows = "nixpkgs";
  };

  outputs = inputs@{ self, nix-darwin, nixpkgs, innocn-color, ... }:
  let
    configuration = { lib, pkgs, config, ... }: {
      environment.variables = {
        EDITOR = "vim";
      };

      fonts.packages = with pkgs; [
        ubuntu-classic source-code-pro vista-fonts dejavu_fonts powerline-fonts libertinus
      ];

      environment.pathsToLink = [
        "/share"
        "/etc"
        "/lib"
      ];
      # List packages installed in system profile. To search by name, run:
      # $ nix-env -qaP | grep wget
      environment.systemPackages = with pkgs; [
        (pkgs.writeShellScriptBin "switch-kvm" (builtins.readFile ./switch-kvm.sh))
        innocn-color.packages.${pkgs.stdenv.hostPlatform.system}.default
        usbutils
        haskellPackages.stack
        alacritty
        nodejs_24
        # admin tools
        mtr htop
        # user commandline softwares
        bash zsh
        zsh-syntax-highlighting
        nix-zsh-completions # needs to remove /nix/store/ym6bnwyjs930lwl9mlvmn21i2dym4hgg-nix-2.8pre20220512_d354fc3/share/zsh/site-functions/_nix
        vim-darwin
        neovim
        # use zsh as the default shell will overwrite several env variables such as configurePhase, which is not desired in some cases
        # zsh-nix-shell # or any-nix-shell
        tmux tmuxPlugins.resurrect
        gnupg pinentry-curses
        wget
        bat
        mosh
        sshfs
        iproute2mac
        eternal-terminal
        # tinc_pre
        # tinc_latest
        gnuplot_qt
        graphviz
        jq
        fuse
        ntfs3g
        shadowsocks-rust
        iperf2
        # Better userland for macOS
        coreutils diffutils findutils gnugrep gnused tree gzip
        hwloc # lstopo
        # llvmPackages_12.llvm llvmPackages_12.clang
        # latex
        # texlive.combined.scheme-full
        yabai skhd
        mpv-unwrapped
        rclone
        discord
        # notion-app
        zotero
        # tailscale
        rustdesk-server
        # unfree softwares
        vscode
        google-chrome
        chatgpt
        betterdisplay
        clash-rs
        linearmouse
        # AI LLM
        claude-code
        # game
        melonDS
      ];

      nixpkgs.config.allowUnfree = true;
      # `nix shell nixpkgs#…` and <nixpkgs> use the nixpkgs this system was built from: a local
      # store path, so nothing is downloaded, and it moves with every `nix flake update` + switch.
      # Do not `nix registry pin`/`add` nixpkgs on top: the user registry wins and goes stale.
      nixpkgs.flake.setFlakeRegistry = true;
      nixpkgs.flake.setNixPath = true;
      # zotero 10 bundles Firefox ESR 140 as its runtime, end-of-life since 2026-10-13;
      # drop this once nixpkgs moves zotero to a newer ESR
      nixpkgs.config.permittedInsecurePackages = [ "firefox-esr-140-bin-unwrapped-140.17.0esr" ];

      # Necessary for using flakes on this system.
      nix.settings.experimental-features = "nix-command flakes";

      # Enable alternative shell support in nix-darwin.
      # programs.fish.enable = true;
      # zsh
      programs.zsh.enable = true;
      # grml runs compinit itself. One dump per zsh version: Apple's /bin/zsh (Alacritty) and nix's zsh
      # (PATH) sharing ~/.zcompdump made each rebuild it for the other, a 0.3-2 s shell start.
      programs.zsh.interactiveShellInit = ''
        COMPDUMPFILE=$HOME/.cache/zcompdump-$ZSH_VERSION
        source ${pkgs.grml-zsh-config}/etc/zsh/zshrc
      '';
      programs.zsh.enableGlobalCompInit = false;
      programs.zsh.promptInit = ""; # otherwise it'll override the grml prompt

      services.openssh.enable = true;
      # services.tailscale.enable = true;

      # Set Git commit hash for darwin-version.
      system.configurationRevision = self.rev or self.dirtyRev or null;

      # Used for backwards compatibility, please read the changelog before changing.
      # $ darwin-rebuild changelog
      system.stateVersion = 6;

      system.primaryUser = "cjr";
      networking.hostName = "cjr-mac";
      system.defaults = {
        dock.autohide = true;
        finder.AppleShowAllExtensions = true;
        screencapture.location = "~/Pictures";
      };

      system.activationScripts.applications.text = lib.mkForce ''
        echo "Setting up /Applications/Nix Apps" >&2
        appsSrc="${config.system.build.applications}/Applications/"
        baseDir="/Applications/Nix Apps"
        mkdir -p "$baseDir"
        ${pkgs.rsync}/bin/rsync --archive --checksum --chmod=-w --copy-unsafe-links --delete "$appsSrc" "$baseDir"
      '';

      # The platform the configuration will be used on.
      nixpkgs.hostPlatform = "aarch64-darwin";
    };
  in
  {
    # Build darwin flake using:
    # $ darwin-rebuild build --flake .#simple
    darwinConfigurations."cjr-mac" = nix-darwin.lib.darwinSystem {
      modules = [
        configuration
        ./rex
      ];
    };

    # darwinPackages = self.darwinConfigurations."cjr-mac".pkgs;
  };
}
