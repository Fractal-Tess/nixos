{
  config,
  pkgs,
  inputs,
  username,
  ...
}:

{
  #============================================================================
  # IMPORTS
  #============================================================================

  imports = [
    # Hardware configuration
    ./hardware-configuration.nix

    # External modules
    inputs.home-manager.nixosModules.default
    inputs.sops-nix.nixosModules.sops

    # Custom NixOS modules
    ../../modules/nixos/default.nix
    ../../modules/nixos/services/gitadel-private-https.nix

    # Personal application configuration
    ./applications.nix

    # System-wide packages
    ./packages.nix
  ];

  #============================================================================
  # SYSTEM CONFIGURATION
  #============================================================================

  # Release version - DO NOT CHANGE unless you know what you're doing
  system.stateVersion = "25.05";

  # Enable GlobalProtect-compatible VPN connections through NetworkManager.
  networking.networkmanager.plugins = [ pkgs.networkmanager-openconnect ];

  # gpvpn.carrierx.com resolves to two firewalls with separate SAML state, and
  # DNS returns them in random order. gpclient, its login window and the
  # NetworkManager auth dialog each look the name up, so one login could land
  # on both and fail. Ranking one firewall first makes every lookup agree,
  # while the other stays in the answer as a fallback.
  networking.getaddrinfo.precedence = {
    # glibc defaults, restated because any entry replaces the whole table
    "::1/128" = 50;
    "::/0" = 40;
    "2002::/16" = 30;
    "::/96" = 20;
    "::ffff:0:0/96" = 10;
    # CarrierX portal02, ahead of portal01 (104.166.97.226)
    "::ffff:162.251.180.130/128" = 15;
  };

  # Enable link dynamic
  programs.nix-ld.enable = true;
  programs.nix-ld.libraries = with pkgs; [
    # Browser/Playwright dependencies
    glib
    glibc
    libxext
    libx11
    libxrender
    libxtst
    libuuid
    # code-cursor # VS Code fork with AI features
  ];

  #============================================================================
  # NIX CONFIGURATION
  #============================================================================

  nix = {
    settings = {
      experimental-features = [
        "nix-command"
        "flakes"
      ];
      auto-optimise-store = true;
      trusted-users = [
        "root"
        "fractal-tess"
      ];
    };

    gc = {
      automatic = true;
      dates = "weekly";
      options = "--delete-older-than 7d";
    };

    nixPath = [ "nixpkgs=${inputs.nixpkgs}" ];
  };

  nixpkgs.config = {
    allowUnfree = true;
    allowBroken = true; # Allow broken packages for fingerprint drivers
    permittedInsecurePackages = [
      "libsoup-2.74.3"
    ];
  };

  #============================================================================
  # HARDWARE CONFIGURATION
  #============================================================================

  # DDC support for external monitor brightness control
  # https://discourse.nixos.org/t/how-to-enable-ddc-brightness-control-i2c-permissions/20800/6
  boot.kernelModules = [ "i2c-dev" ];
  boot.kernelParams = [
    "amd_pstate=active" # Use active mode for better power management on AMD CPUs
    "pcie_aspm=powersupersave" # Aggressive PCIe ASPM for power saving
    "processor.max_cstate=9" # Allow deeper CPU C-states
    "intel_idle.max_cstate=9" # Allow deeper idle states (works on AMD too)
    "nvme_core.default_ps_max_latency_us=5500" # NVMe aggressive power saving
  ];

  # Optimize I/O scheduler for better power efficiency
  services.udev.extraRules = ''
    # Use deadline scheduler for better power efficiency on SSDs/NVMe
    ACTION=="add|change", KERNEL=="sd[a-z]", ATTR{queue/scheduler}="deadline"
    ACTION=="add|change", KERNEL=="nvme[0-9]*", ATTR{queue/scheduler}="none"
    # DDC support for external monitor brightness control
    KERNEL=="i2c-[0-9]*", GROUP="i2c", MODE="0660"
  '';
  hardware.i2c.enable = true;

  # VMware virtualization support
  # Disabled due to build stuck issue (vmware-unpack-env-17.6.4-bwrap)
  # virtualisation.vmware.host.enable = true;

  # Bluetooth
  hardware.bluetooth.enable = true;
  hardware.bluetooth.powerOnBoot = true;
  hardware.bluetooth.settings = {
    # Skip GATT client setup on incoming connections. The ULT FIELD 1
    # stopped replying after Client Supported Features was written; an
    # incoming reconnect with this disabled completed A2DP setup.
    GATT.Client = false;
    Policy = {
      AutoEnable = true;
      AvrcpAbsoluteVolume = true;
    };
  };
  services.blueman.enable = true;

  # The RTL8821CE combo card shares one antenna between Wi-Fi and Bluetooth, and
  # the Wi-Fi driver (rtw88) arbitrates it. Power saving on either half makes the
  # Bluetooth side go deaf mid-connection (links time out, scans come back empty).
  boot.extraModprobeConfig = ''
    options btusb enable_autosuspend=0
    options rtw88_core disable_lps_deep=y
    options rtw88_pci disable_aspm=y
  '';

  # Only advertise standard A2DP codecs. With PipeWire's full list (LDAC, aptX,
  # opus_05, faststream, ...) the Sony ULT Field 1 hangs while probing kiwi's
  # endpoints when it reconnects on its own, and the link times out.
  services.pipewire.wireplumber.extraConfig."12-bluetooth-codecs" = {
    "monitor.bluez.properties" = {
      "bluez5.codecs" = [
        "sbc"
        "sbc_xq"
        "aac"
      ];
      "bluez5.roles" = [
        "a2dp_sink"
        "a2dp_source"
        "hfp_ag"
      ];
    };
    "monitor.bluez.rules" = [
      {
        matches = [ { "device.name" = "bluez_card.74_68_59_F2_55_5C"; } ];
        actions.update-props."bluetooth.disable-autoswitch" = true;
      }
    ];
  };

  # Unblock bluetooth rfkill soft-block on boot (systemd-rfkill restores off state otherwise)
  systemd.services.bluetooth-rfkill-unblock = {
    description = "Unblock bluetooth rfkill on boot";
    before = [ "bluetooth.service" ];
    wantedBy = [ "bluetooth.service" ];
    serviceConfig = {
      Type = "oneshot";
      ExecStart = "/run/current-system/sw/bin/rfkill unblock bluetooth";
    };
  };

  # Memory management - use zram + hardware swap partition
  zramSwap.enable = true;

  #============================================================================
  # CUSTOM MODULES CONFIGURATION
  #============================================================================

  modules = {
    # Hardware drivers
    drivers.amd.enable = true;

    # Security
    security.noSudoPassword = true;

    # Display system
    display = {
      hyprland.enable = true;
      waybar.enable = true;
      sddm.enable = true;
    };

    # Services
    services = {
      sshd.enable = true;
      nessus.enable = true;
      automount.enable = true;

      # Share this host's folders and mount the others' at /mnt/<host>/<share>
      # (see modules/nixos/services/samba)
      samba.fleet.enable = true;

      calendar.enable = true;
      syncthing = {
        enable = true;
        guiAddress = "0.0.0.0:8384";
        overrideDevices = false;
        overrideFolders = false;
        guiUser = "vgfractal";
        guiPasswordFile = "/home/fractal-tess/.config/secrets/syncthing/pass";
        claude = {
          devices = [
            "vd"
            "rpi4"
          ];
          # Refresh order across hosts: vd, then kiwi.
          refreshBeforeMinutes = 60;
          repairAfterMinutes = 6;
        };
        # Same order for Codex, a couple of hours apart.
        codex.refreshBeforeHours = 68;
        settings = {
          devices = {
            rpi4 = {
              id = "3HSM7FA-L5HS5NJ-6OHVPUN-P3PBU5R-7GCHWE7-PQ4ZM6S-Y6J2PK6-FPFA6AM";
              addresses = [ "tcp://rpi4.netbird.cloud" ];
            };
            "vd" = {
              id = "EMPKFGK-UVXVPWQ-U2XOBDT-GIBZPXG-CTFEFFC-AV3OFNI-ZOCPY3M-UHOSCQ6";
              addresses = [ "tcp://vd.netbird.cloud" ];
              untrusted = false;
            };
          };
          folders = {
            "obsidian-vault" = {
              path = "/home/fractal-tess/dev/obsidian";
              id = "obsidian-vault";
              label = "Obsidian Vault";
              devices = [ "vd" ];
            };
            "vivaldi-default" = {
              path = "/home/fractal-tess/.config/vivaldi/Default/Sessions";
              id = "vivaldi-default";
              label = "Vivaldi Default Sessions";
              devices = [ "vd" ];
            };
            "vivaldi-profile1" = {
              path = "/home/fractal-tess/.config/vivaldi/Profile 1/Sessions";
              id = "vivaldi-profile1";
              label = "Vivaldi Profile 1 Sessions";
              devices = [ "vd" ];
            };
          };
        };
      };
      cliproxyapi = {
        enable = true;
        proxyOnly = true;
        requireApiKey = true;
        listenAddress = "100.91.126.8";
        proxyPort = 8317;
      };

      # Every secret module under modules/nixos/services/sops is on by default.
      sops.enable = true;

      # Virtualization
      virtualization = {
        docker = {
          enable = true;
          rootless = true;
          devtools = true;
        };
        kubernetes.enable = true;
      };

      # Remote Desktop (Sunshine host + Moonlight client)
      # Provides low-latency remote desktop/game streaming over Wayland
      remote-desktop = {
        enable = true;
        sunshine = {
          enable = false; # Temporarily disabled - build failure
          autoStart = true;
          capSysAdmin = true; # Required for Wayland/KMS capture
          openFirewall = true;
          avahi = true;
        };
        moonlight = true; # Install Moonlight client
      };
    };

  };

  services.flaresolverr.enable = true;
  systemd.services.flaresolverr.environment = {
    HOST = "100.91.126.8";
    TEST_URL = "https://example.com/";
  };
  networking.firewall.interfaces.wt0.allowedTCPPorts = [ 8191 ];

  networking.firewall.allowedTCPPorts = [
    631
    8384
  ];

  #============================================================================
  # SYSTEM PACKAGES & PROGRAMS
  #============================================================================

  # Enable SANE for scanner support
  hardware.sane = {
    enable = true;
    extraBackends = with pkgs; [
      sane-airscan # Driverless scanning
      hplip # HP scanner backend (includes libsane-hpaio)
    ];
  };

  # Wireshark configuration - enables packet capture for non-root users
  # This automatically sets up dumpcap with CAP_NET_RAW and CAP_NET_ADMIN capabilities
  programs.wireshark.enable = true;

  # Graphics stack baseline for boot stability on new generations
  hardware.graphics = {
    enable = true;
    enable32Bit = true;
    extraPackages = with pkgs; [
      mesa # Provides radeonsi VA-API driver for AMD HW encoding/decoding
      libva-utils # vainfo tool for verifying VAAPI works
    ];
  };

  # Gaming configuration
  programs.steam = {
    enable = true;
    protontricks.enable = true; # Wine prefix management
    gamescopeSession.enable = true; # Better gaming performance

    # Enhanced compatibility
    extraCompatPackages = with pkgs; [
      #protonup
    ];

    # Required libraries for Wine/Proton
    extraPackages = with pkgs; [
      # Basic dependencies
      keyutils
      libkrb5
      libpng
      libpulseaudio

      # Media support
      gst_all_1.gst-plugins-base
      gst_all_1.gst-plugins-good

      # 32-bit libraries
      pkgsi686Linux.keyutils
      pkgsi686Linux.libkrb5
    ];
  };

  #============================================================================
  # NETWORKING AND DNS CONFIGURATION
  #============================================================================

  # Custom hosts file entries for local DNS resolution
  networking.extraHosts = ''
    127.0.0.1 web.local
    ::1 web.local
  '';

  #============================================================================
  # SECURITY & CERTIFICATES
  #============================================================================

  # Custom CA certificates
  security.pki.certificateFiles = [ ../../config/certs/carrierx.crt ];

  # PAM integration for GNOME Keyring automatic unlock on login
  security.pam.services.login.enableGnomeKeyring = true;
  security.pam.services.sddm.enableGnomeKeyring = true;

  #============================================================================
  # SYSTEM SERVICES
  #============================================================================

  # Core system services
  services = {
    dbus.enable = true;
    gvfs.enable = true;

    # GNOME Keyring - secure credential storage
    gnome.gnome-keyring.enable = true;

    # Printing support - CUPS configuration
    printing = {
      enable = true;

      # Start CUPS on boot
      startWhenNeeded = true;

      # Default paper size and language
      defaultShared = true;

      # Drivers for common printers
      drivers = with pkgs; [
        # Generic drivers
        cups-filters
        foomatic-filters
        gutenprint

        # HP printer drivers
        hplip

        # Brother printer drivers
        brlaser

        # Epson printer drivers
        epson-escpr

        # Samsung printer drivers
        splix

        # Lexmark printer drivers
        postscript-lexmark

        # PostScript printer support
        ghostscript
      ];

      # Additional CUPS settings
      extraConf = ''
        # Allow remote administration
        <Location /admin>
          Order allow,deny
          Allow localhost
          Allow @LOCAL
        </Location>

        # Log level for troubleshooting
        LogLevel info
      '';
    };

    # Enable Avahi for automatic printer discovery
    avahi = {
      enable = true;
      nssmdns4 = true;
      openFirewall = true;

      # Publish CUPS printers on the network
      settings.publish = {
        disable-publishing = false;
        disable-user-service-publishing = false;
        publish-addresses = true;
      };
    };

    # Systemd logind configuration for lid switch handling
    logind = {
      settings = {
        Login = {
          HandleLidSwitch = "suspend"; # Suspend when lid is closed
          HandleLidSwitchExternalPower = "suspend"; # Also suspend when on external power
          HandleLidSwitchDocked = "ignore"; # Don't suspend when docked
        };
      };
    };

    # TLP - Power management for laptop
    tlp = {
      enable = true;
      settings = {
        # CPU driver operation mode
        CPU_DRIVER_OPMODE_ON_AC = "active";
        CPU_DRIVER_OPMODE_ON_BAT = "active";

        # CPU scaling governors
        CPU_SCALING_GOVERNOR_ON_AC = "performance";
        CPU_SCALING_GOVERNOR_ON_BAT = "performance";

        # Energy performance policies
        CPU_ENERGY_PERF_POLICY_ON_AC = "performance";
        CPU_ENERGY_PERF_POLICY_ON_BAT = "default";

        CPU_BOOST_ON_AC = 1;

        # CPU frequency limits (in kHz) - Aggressively limited for efficiency
        # Limiting max frequency to reduce heat and power consumption
        CPU_SCALING_MIN_FREQ_ON_AC = 2000000; # ~2GHz minimum for stability
        CPU_SCALING_MAX_FREQ_ON_AC = 3700000; # 3.7GHz max on AC (-200MHz)
        CPU_SCALING_MIN_FREQ_ON_BAT = 1400000; # ~1.4GHz minimum on battery
        CPU_SCALING_MAX_FREQ_ON_BAT = 3200000; # 3.2GHz max on battery for efficiency (-200MHz)

        # Keep the Bluetooth chip out of USB autosuspend (it drops links when suspended)
        USB_EXCLUDE_BTUSB = 1;
      };
    };

    power-profiles-daemon.enable = false;

    # UPower - Shut down at 10% so the USB-C charger can still negotiate PD
    # (this machine won't charge over USB-C from a fully drained battery).
    # Runs system-wide, so it also covers the SDDM login screen.
    upower = {
      enable = true;
      usePercentageForPolicy = true; # Time estimates are unreliable with this generic battery gauge
      percentageLow = 15;
      percentageCritical = 12;
      percentageAction = 10;
      criticalPowerAction = "PowerOff";
    };
  };

  #============================================================================
  # USER CONFIGURATION
  #============================================================================

  users = {
    mutableUsers = true;

    users.${username} = {
      isNormalUser = true;
      description = "default user";
      password = "password";
      extraGroups = [
        "networkmanager"
        "wheel"
        "video"
        "input" # Required for Sunshine remote desktop input
        "fractal-tess"
        "wireshark"
        "lp" # Allow printer management
        "scanner" # Allow scanner usage
      ];
      packages = [ ];
    };

    groups.${username} = {
      members = [ username ];
    };
  };

  #============================================================================
  # HOME MANAGER CONFIGURATION
  #============================================================================

  home-manager = {
    useGlobalPkgs = true;
    useUserPackages = true;
    extraSpecialArgs = { inherit inputs username; };
    users."${username}" = import ./home.nix;
    backupFileExtension = "hm-bak";
  };

  #============================================================================
  # FONTS
  #============================================================================

  fonts.packages = with pkgs; [
    adwaita-fonts
    nerd-fonts.caskaydia-cove
    nerd-fonts.caskaydia-mono
    nerd-fonts.jetbrains-mono
    font-awesome
    powerline-fonts
    powerline-symbols
  ];

  #============================================================================
  # ENVIRONMENT VARIABLES
  #============================================================================

  environment.variables = {
    # Used by the wallpaper script to determine which wallpaper script to use
    WALLPAPER_TYPE = "WAYPAPER";
    # Default editor configuration
    VISUAL = "nvim";
    SUDO_EDITOR = "nvim";
    EDITOR = "nvim";

    # Development tools
    DIRENV_LOG_FORMAT = ""; # Silence direnv logging

    # Qt applications backend
    QT_QPA_PLATFORM = "xcb";

    # GTK theme and cursor settings
    GTK_THEME = "Adwaita:dark"; # Dark GTK theme
    XCURSOR_THEME = "Bibata-Modern-Ice"; # Matching cursor theme
    XCURSOR_SIZE = "24"; # Default cursor size

    # Wayland support
    NIXOS_OZONE_WL = "1"; # Enable Wayland support in Electron/Ozone apps
    MOZ_USE_WAYLAND = 1; # Enable Wayland support in Firefox
    MOZ_USE_XINPUT2 = 1; # Enable XInput2 for better input handling

    # Playwright config is set per-user in home.nix (needs a writable path,
    # not the read-only Nix store). See home.activation.setupPlaywrightBrowsers.
    AGENT_BROWSER_EXECUTABLE_PATH = "/run/current-system/sw/bin/chromium";
  };
}
