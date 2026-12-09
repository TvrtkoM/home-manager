# Personal Linux machine: common.nix plus the Linux-only bits.
{ lib, pkgs, ... }:

{
  imports = [ ../modules/common.nix ];

  home.username = "tvrtko-majstorovic";
  home.homeDirectory = "/home/tvrtko-majstorovic";

  programs.git.settings.user.email = "tvrtkomaj@gmail.com";

  home.packages = with pkgs; [ xclip ];

  # Makes fonts from home.packages visible to fontconfig by writing
  # ~/.config/fontconfig/conf.d/10-hm-fonts.conf pointing at the Nix profile.
  fonts.fontconfig.enable = true;

  programs.zsh.initContent = lib.mkMerge [
    # Must run before anything that needs Nix binaries on PATH (e.g. tinty).
    (lib.mkBefore ''
      # Single-user Nix install: nothing at the system level puts Nix on PATH,
      # and ~/.profile (which used to) is gone, so this has to source nix.sh.
      if [ -z "''${__NIX_PROFILE_SOURCED-}" ]; then
        export __NIX_PROFILE_SOURCED=1
        if [ -e "$HOME/.nix-profile/etc/profile.d/nix.sh" ]; then
          . "$HOME/.nix-profile/etc/profile.d/nix.sh"
        fi
      fi
    '')
    ''
      # using xclip instead wl-copy for pass
      pass() { WAYLAND_DISPLAY= command pass "$@" }
    ''
  ];

  programs.tmux.extraConfig = ''
    bind -T copy-mode    MouseDragEnd1Pane send -X copy-pipe-and-cancel "xclip -i -selection clipboard"
    bind -T copy-mode    Enter             send -X copy-pipe-and-cancel "xclip -i -selection clipboard"
    bind -T copy-mode-vi MouseDragEnd1Pane send -X copy-pipe-and-cancel "xclip -i -selection clipboard"
    bind -T copy-mode-vi Enter             send -X copy-pipe-and-cancel "xclip -i -selection clipboard"
  '';
}
