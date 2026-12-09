# Shared by every host: everything except what only works on one platform
# (clipboard tools, Nix-on-PATH bootstrapping, ...), which lives in hosts/.
{ config, pkgs, ... }:

let
  php = pkgs.php84.buildEnv {
    extraConfig = ''
      memory_limit = 1G
    '';
  };

  # laravel-ls: Laravel language server (Go). Not in nixpkgs, so built here.
  laravel-ls = pkgs.buildGoModule rec {
    pname = "laravel-ls";
    version = "0.1.0";
    src = pkgs.fetchFromGitHub {
      owner = "laravel-ls";
      repo = "laravel-ls";
      rev = "v${version}";
      hash = "sha256-RR3qYi8Lyx+z+KmpQj456P5youINDxQzfv9cyhrywEs=";
    };
    # It bundles tree-sitter grammars whose C sources live outside the imported
    # Go package; `go mod vendor` strips them and cgo fails. proxyVendor keeps
    # the full module cache instead (and changes vendorHash).
    proxyVendor = true;
    vendorHash = "sha256-fWbB4FclmSnfQxKFetn5RCPY1jlsm7PeO3VFAZresr4=";
    subPackages = [ "cmd/laravel-ls" ];
    ldflags = [
      "-s"
      "-w"
      "-X main.version=${version}"
    ];
    meta.mainProgram = "laravel-ls";
  };
in
{
  # This value determines the Home Manager release that your configuration is
  # compatible with. Don't change it without reading the release notes.
  home.stateVersion = "26.05";

  home.packages = with pkgs; [
    ripgrep
    neovim
    lazygit
    starship
    nb
    fzf
    jq
    tmux
    tree-sitter
    nerd-fonts.jetbrains-mono

    nodejs_24

    # language servers and formatters
    vtsls
    lua-language-server
    vscode-langservers-extracted
    typescript-language-server
    tailwindcss-language-server
    vue-language-server
    prettierd
    nixd
    nixfmt
    tree-sitter-grammars.tree-sitter-sql

    angular-language-server

    luarocks

    direnv

    pass
    htop
    fd
    tinty

    rustup

    php
    php.packages.composer
    php.packages.php-cs-fixer # PHP formatter (conform runs `php-cs-fixer`)
    intelephense # PHP LSP (unfree — whitelisted in flake.nix)
    laravel-ls # Laravel LSP for blade (defined in the let block)
    frankenphp

    basedpyright
    ruff
    uv

    emmet-language-server
    blade-formatter
  ];

  programs.zsh = {
    enable = true;
    enableCompletion = true;
    autosuggestion.enable = true;
    syntaxHighlighting.enable = true;

    history = {
      size = 50000;
      save = 50000;
      ignoreDups = true;
      ignoreSpace = true;
      share = true;
    };

    shellAliases = {
    };

    # Angular CLI can't append this itself because ~/.zshrc is a read-only Nix store symlink.
    initContent = ''
      tinty init

      if command -v ng >/dev/null; then
        source <(ng completion script)
      fi
    '';

    oh-my-zsh = {
      enable = true;
      theme = "";
      plugins = [
        "git"
        "fzf"
        "pass"
      ];
    };
  };

  programs.git = {
    enable = true;

    settings = {
      init.defaultBranch = "main";
      user.name = "Tvrtko Majstorović";
      # user.email is set per host.
    };

    # Writes ~/.config/git/ignore and points core.excludesfile at it.
    ignores = [
      ".history/"
      "node_modules/"
      "tmp/"
      "dist/"
      "**/.claude/settings.local.json"
    ];
  };

  programs.starship = {
    enable = true;
    settings = {
      add_newline = false;
      nix_shell = {
        symbol = "❄ ";
      };
    };
  };

  programs.fzf = {
    enable = true;
    enableZshIntegration = true;
  };

  programs.tmux = {
    enable = true;
    shortcut = "a";
    keyMode = "vi";
    terminal = "tmux-256color";
    # Clipboard bindings are per host (xclip on Linux, pbcopy on macOS).
    extraConfig = ''
      set -g mouse on
      set -as terminal-features \",xterm-256color:RGB\"
      set -as terminal-features \",xterm-256color:usstyle\"
      set -g allow-passthrough on
      set -g focus-events on
    '';
  };

  programs.direnv = {
    enable = true;
    nix-direnv.enable = true;
    enableZshIntegration = true;
  };

  home.file.".npmrc".text = ''
    min-release-age=3
    ignore-scripts=true
    prefix=${config.home.homeDirectory}/.local
  '';

  home.sessionPath = [
    # pipx, pip --user, and anything else following the XDG user-binary convention.
    "$HOME/.local/bin"
    "$HOME/bin"
    # Binaries from `cargo install`
    "$HOME/.cargo/bin"
    # Binaries from `composer global require` (e.g. the `laravel` installer).
    # COMPOSER_HOME defaults to XDG ~/.config/composer, so global bins land here.
    "$HOME/.config/composer/vendor/bin"
  ];

  home.sessionVariables = {
    EDITOR = "nvim";
    VISUAL = "nvim";
    CLAUDE_CODE_TMUX_TRUECOLOR = 1;
  };

  # Let Home Manager install and manage itself.
  programs.home-manager.enable = true;
}
