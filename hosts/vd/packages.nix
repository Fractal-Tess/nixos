{
  inputs,
  lib,
  pkgs,
  ...
}:

let
  globalProtectGuiPackage =
    inputs.globalprotect-openconnect.packages.${pkgs.stdenv.hostPlatform.system}.default;
  globalProtectGui = pkgs.runCommand "globalprotect-openconnect-gui" { } ''
    mkdir -p $out/bin $out/share

    cat >$out/bin/gp-gui <<'EOF'
    #!${pkgs.runtimeShell}
    exec ${globalProtectGuiPackage}/bin/gpclient launch-gui "$@"
    EOF
    chmod +x $out/bin/gp-gui

    ln -s ${globalProtectGuiPackage}/bin/gpgui $out/bin/gpgui
    ln -s ${globalProtectGuiPackage}/bin/gpgui-helper $out/bin/gpgui-helper
    ln -s ${globalProtectGuiPackage}/bin/gpservice $out/bin/gpservice

    cp -r ${globalProtectGuiPackage}/share/. $out/share/
    # The copy keeps the store's read-only modes; sed -i needs to write
    # beside the file.
    chmod -R u+w $out/share
    # Point the launcher at the wrapper above. Upstream has rewritten this
    # line more than once, so replace it whole; fail if it disappears.
    desktop=$out/share/applications/gpgui.desktop
    grep -q '^Exec=' "$desktop" || { echo "gpgui.desktop has no Exec line" >&2; exit 1; }
    sed -i "s|^Exec=.*|Exec=$out/bin/gp-gui %u|" "$desktop"
  '';
in
{
  #============================================================================
  # SYSTEM-WIDE PACKAGES
  #============================================================================

  environment.systemPackages = with pkgs; [

    #--------------------------------------------------------------------------
    # SYSTEM UTILITIES
    #--------------------------------------------------------------------------

    # USB and boot tools
    ventoy # Bootable USB creation tool

    # Hardware monitoring and control
    lm_sensors # Hardware monitoring tools
    btop-cuda # A btop application with nvidia support
    nvtopPackages.nvidia # NVIDIA GPU monitoring
    ddcutil # Monitor control utility (DDC/CI)
    usbutils # USB device utilities

    # File system tools
    sshfs # Mount remote filesystems over SSH
    gparted # Partition editor
    parted # Command-line partition tool
    bleachbit # System cleaner
    trash-cli # FreeDesktop.org trash interface
    dysk # Modern disk usage utility with visual tree representation
    tree # Directory tree display utility
    eza # Modern replacement for ls with color and Git integration

    # File managers
    thunar # Lightweight file manager
    tumbler # Thumbnail service for Thunar
    pcmanfm # Alternative lightweight file manager
    yazi # Terminal file manager with image preview

    # Archive management
    engrampa # Archive manager
    p7zip # 7-Zip implementation
    unzip # Extract compressed files in a ZIP archive
    zip # Create and extract ZIP archives

    # Search and text processing
    fzf # Command-line fuzzy finder
    ripgrep # Fast search tool (grep alternative)
    sd # Intuitive find & replace CLI
    jq # Command-line JSON processor
    yq # YAML/XML processor (jq for YAML)
    gron # Make JSON greppable
    fx # Command-line JSON processing tool
    calc # Command-line calculator

    # Process management and system info
    procs # Modern replacement for ps
    bottom # Cross-platform graphical process/system monitor
    htop # Interactive process viewer

    # Security and secrets
    sops # Secret management tool
    seahorse # GUI for GNOME Keyring
    openssl # Cryptography toolkit
    infisical # Infisical CLI for secret management

    #--------------------------------------------------------------------------
    # NETWORKING TOOLS
    #--------------------------------------------------------------------------

    # Network analysis and monitoring
    ngrok # Expose local servers to the internet
    lsof # Tool to list open files
    nmap # Network discovery and security auditing
    netscanner # Network scanner
    wireshark # Network protocol analyzer
    netcat # Networking utility for reading/writing network connections
    iperf3 # Network performance measurement
    bandwhich # Terminal bandwidth utilization tool
    nload # Console application which monitors network traffic
    speedtest-cli # Command line interface for testing internet bandwidth

    # Network management
    networkmanagerapplet # Network manager system tray
    openconnect # CLI client with Palo Alto GlobalProtect support
    openvpn # Open-source VPN solution
    proton-vpn # Proton VPN client
    gpclient # Interactively authenticate to GlobalProtect VPNs that require SAML
    (lib.hiPrio globalProtectGui) # Graphical GlobalProtect client; keeps the existing gpclient CLI intact
    gst_all_1.gst-plugins-base # GStreamer base plugins (appsink, needed by gpclient)
    gst_all_1.gst-plugins-good # GStreamer good plugins
    wakeonlan # Wake devices using Wake-on-LAN

    # Network testing and analysis
    hping # TCP/IP packet assembler/analyzer
    oha # HTTP load generator
    mtr # Network diagnostic tool combining ping and traceroute
    dig # DNS lookup tool
    whois # Whois client for domain/IP information

    #--------------------------------------------------------------------------
    # ELECTRONICS DESIGN TOOLS
    #--------------------------------------------------------------------------

    # kicad # Electronics design automation (EDA) for PCB design — disabled for storage cleanup
    (octaveFull.withPackages (
      ps: with ps; [
        communications
        geometry
        statistics
      ]
    ))

    #--------------------------------------------------------------------------
    # DEVELOPMENT TOOLS
    #--------------------------------------------------------------------------

    # Testing
    appimage-run # AppImage execution support
    opencode # OpenCode terminal coding assistant
    cursor-cli # Command-line interface for Cursor AI editor
    antigravity-cli # Google Antigravity terminal agent (agy)
    gogcli # Google Workspace CLI for Gmail, Calendar, Drive, Contacts, Sheets, and Docs

    # AI / LLM
    vllm # High-throughput and memory-efficient inference engine for LLMs
    llama-cpp-cuda # llama.cpp with CUDA support for local GGUF inference
    # Programming languages and runtimes
    nodejs_22 # JavaScript runtime
    pnpm # Fast, disk space efficient package manager
    bun # Fast, modern, all-in-one JavaScript runtime
    python3 # Python programming language
    uv # Python package installer and resolver
    gcc # GNU Compiler Collection
    clang-tools # C/C++ compiler toolchain
    sqlite # SQLite database engine
    rustc # Rust compiler
    cargo # Rust package manager

    # Build tools
    gnumake # Build automation tool

    # Development utilities
    devenv # Fast, declarative, reproducible dev environments
    # flyctl # Command-line tool for fly.io
    hyperfine # Command-line benchmarking tool
    tokei # Count code statistics by language
    entr # Run arbitrary commands when files change
    watchexec # Execute commands in response to file modifications
    grex # Generate regular expressions from test cases

    # Version control
    gh # GitHub CLI
    glab # GitLab CLI
    wrangler # Cloudflare CLI for Workers, DNS, and account resources
    tea # Gitea CLI tool
    lazygit # Simple terminal UI for git
    graphite-cli # CLI for creating stacked git changes
    git-fame # Git repository statistics by contributor

    #--------------------------------------------------------------------------
    # LANGUAGE SERVERS & FORMATTERS
    #--------------------------------------------------------------------------

    # Language servers
    svelte-language-server # Svelte language server
    emmet-language-server # Emmet language server
    tailwindcss-language-server # Tailwind CSS language server
    typescript-language-server # TypeScript language server
    astro-language-server # Astro language server
    vscode-langservers-extracted # HTML/CSS/JSON language servers
    package-version-server # NPM package version server
    docker-compose-language-service # Docker Compose language server
    dockerfile-language-server # Dockerfile language server
    rust-analyzer # Rust language server
    lua-language-server # Lua language server
    bash-language-server # Bash language server
    yaml-language-server # YAML language server
    phpactor # PHP language server
    nixd # Nix language server
    nil # Alternative Nix language server
    sqls # SQL language server
    gopls # Go language server

    # Formatters
    stylua # Lua code formatter
    nixpkgs-fmt # Nix code formatter
    nixfmt # Nix code formatter
    prettierd # Code formatter daemon

    #--------------------------------------------------------------------------
    # MULTIMEDIA TOOLS
    #--------------------------------------------------------------------------

    # Audio/Video processing
    ffmpeg-full # Complete multimedia solution
    cava # Console-based audio visualizer

    # Media players
    vlc # Versatile media player
    mpv # Minimalist video player

    # Image viewers and editors
    nomacs # Image viewer
    gimp # GNU Image Manipulation Program
    inkscape # Vector graphics editor

    # Video editing and streaming
    # kdePackages.kdenlive # Video editor
    obs-studio # Streaming and recording software
    kooha # Screen recorder for Wayland
    # blender # 3D modeling and animation — disabled for storage cleanup

    # Audio editing
    # audacity # Audio editor and recorder (disabled: 4.0.0 fails to build on nixpkgs 2026-10-20)

    #--------------------------------------------------------------------------
    # WAYLAND/HYPRLAND UTILITIES
    #--------------------------------------------------------------------------

    awww # Animated wallpaper daemon for Wayland
    matugen # Material You color palette generator from wallpaper
    waypaper # Wallpaper manager for Wayland
    wl-clipboard # Clipboard utilities for Wayland
    cliphist # Temporary rollback path during the clip-sync soak
    wtype # Text input simulation for Wayland (required for Handy app)
    libayatana-appindicator # System tray support for apps (required for Handy)
    grim # Screenshot utility for Wayland (required by satty)
    slurp # Region selector for Wayland (required by satty)
    satty # Screenshot annotation tool for Wayland
    hyprpicker # Color picker for Hyprland
    swaynotificationcenter # Notification daemon for Wayland
    # gource # Version control visualization (temporarily disabled - build failure)

    #--------------------------------------------------------------------------
    # GUI APPLICATIONS
    #--------------------------------------------------------------------------

    # Application launchers
    rofi # Launcher used by the Hyprland desktop config
    rofi-calc # Calculator mode for rofi launcher
    terax # AI-native terminal emulator

    # Web browsers
    # firefox # Open-source web browser — disabled for storage cleanup
    google-chrome # Google's web browser
    vivaldi # Feature-rich web browser
    vivaldi-ffmpeg-codecs # Video codecs for Vivaldi
    # microsoft-edge # Microsoft's web browser (temporarily disabled - version unavailable)
    tor-browser # Privacy-focused browser

    # Media downloaders
    yt-dlp # Video/audio downloader
    aria2 # Multi-protocol download utility

    # Terminals
    neovim # Terminal text editor

    # System tools
    # rpi-imager # Raspberry Pi Imaging Utility (temporarily disabled due to build issues)
    f3 # SD card checker

    #--------------------------------------------------------------------------
    # COMMUNICATION
    #--------------------------------------------------------------------------

    discord # Voice, video and text chat
    telegram-desktop # Messaging app
    viber # Instant messaging
    slack # Team collaboration platform (temporarily disabled due to download failure)

    #--------------------------------------------------------------------------
    # BLUETOOTH UTILITIES
    #--------------------------------------------------------------------------

    blueman # Bluetooth GUI manager
    carla # Audio plugin host (useful for Bluetooth audio testing)

    #--------------------------------------------------------------------------
    # OFFICE & PRODUCTIVITY
    #--------------------------------------------------------------------------

    # libreoffice # Office suite -- TEMPORARILY DISABLED (binary cache miss, source build too slow)
    obsidian # Knowledge base and note-taking
    bitwarden-desktop # Password manager

    #--------------------------------------------------------------------------
    # DEVELOPMENT ENVIRONMENTS
    #--------------------------------------------------------------------------

    zed-editor # Zed editor
    tradingview # Trading platform desktop app
    tws # Interactive Brokers Trader Workstation
    dbgate # Database manager
    postman # API development environment
    filezilla # FTP client

    #--------------------------------------------------------------------------
    # GAMING
    #--------------------------------------------------------------------------

    polymc # Minecraft launcher
    heroic # Game launcher
    mangohud # FPS counter overlay
    protonup-qt # Proton version manager
    # (lutris.override { extraPkgs = pkgs: [ ]; }) # Game manager

    #--------------------------------------------------------------------------
    # TERMINAL ENHANCEMENTS
    #--------------------------------------------------------------------------

    # Terminal multiplexers
    tmux # Terminal multiplexer
    zellij # Terminal multiplexer with layouts and session management

    # System information and utilities
    nitch # Lightweight system information fetch
    fastfetch # Fast system information tool
    lolcat # Rainbow text output
    nh # Nix helper CLI
    zathura # Document viewer
    man-pages # Linux manual pages

    # Modern CLI replacements and enhancements
    bat # Modern cat replacement with syntax highlighting
    fd # Modern find replacement
    zoxide # Smarter cd command with frecency
    tldr # Simplified man pages
    duf # Modern df replacement with better output
    dust # Modern du replacement

    #--------------------------------------------------------------------------
    # THEMING & CUSTOMIZATION
    #--------------------------------------------------------------------------

    font-manager # Font management tool

    #--------------------------------------------------------------------------
    # MISCELLANEOUS
    #--------------------------------------------------------------------------

    qbittorrent # BitTorrent client
    stress # System stress testing tool
    xppen_3 # Drawing tablet

    #--------------------------------------------------------------------------
    # BLUETOOTH & AUDIO (from existing configuration.nix)
    #--------------------------------------------------------------------------

    brightnessctl # Brightness control for laptops
    bluez # Bluetooth stack
    bluez-tools # Bluetooth command line tools
    bluetuith # TUI Bluetooth manager
    pavucontrol # Audio control (for Bluetooth audio devices)

    # Volume knob monitoring dependencies
    evtest # Input device event monitoring
    libnotify # For notify-send command
    pulseaudio # For pactl command
  ];
}
