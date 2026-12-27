{ config, inputs, pkgs, ... }:

let
  lanInterface = config.fbl.network.interfaces.cr01Lan;
  lanAddress = config.fbl.network.hosts.cr01;
  lanPrefix = config.fbl.network.lan.prefixLength;
  lanGateway = config.fbl.network.lan.gateway;
  publicDns = config.fbl.network.upstream.publicDns;
  sshPort = config.fbl.ports.tcp.ssh;
in
{
  imports = [

    #hardware and storage configs
    ./hardware-configuration.nix
    ./mirror-backup.nix
    ./storage.nix
    ../../modules/common.nix
    ../../modules/system/cr01-build-survivability.nix
    
    #services

    ../../modules/services/nix-serve.nix
    ../../modules/services/ollama.nix
    ../../modules/services/open-webui.nix
    ../../modules/services/suricata.nix
    #../../modules/services/comfyui.nix
    ../../modules/services/authentik.nix
    ../../modules/services/fail2ban.nix
    ../../modules/services/cr-monitoring-exporters.nix
    ../../modules/services/prometheus.nix
    ../../modules/services/network-diagnostics.nix
    ../../modules/services/grafana.nix
    ../../modules/services/nextcloud.nix
    ../../modules/services/jellyfin.nix
    ../../modules/services/qbittorrent.nix
    ../../modules/services/v2ray.nix
    ../../modules/services/metube.nix
    ../../modules/services/zapret2.nix
    ../../modules/services/unbound.nix
    ../../modules/services/dnscrypt-proxy.nix
    ../../modules/services/gitea.nix
    ../../modules/services/searxng.nix
    
    #other modules

    ../../modules/desktop/fluxbox.nix
    ../../modules/cyber
    ../../modules/projects/esp.nix

    #programs

    ../../modules/programs/vscodium.nix
    ../../modules/programs/steam.nix
    ../../modules/programs/mangohud.nix
  ];

  boot.loader.systemd-boot.enable = true;
  boot.loader.efi.canTouchEfiVariables = true;

  # Cr01 hot tier: ADATA LEGEND 710 NVMe. /nix is intentionally kept on
  # rebuildable fast storage and is not part of CR01_MIRROR.
  fileSystems."/nix" = {
    device = "/dev/disk/by-uuid/0651b5d7-075a-45e7-8a8b-83f38715feea";
    fsType = "ext4";
  };

  # Cr01 is the primary FBL binary-cache host. Keep store paths until an
  # explicit/manual garbage collection so builds from other hosts can remain
  # available through nix-serve. Boot-menu history is still capped separately.
  nix.gc = {
    automatic = true;
    dates = "weekly";
    options = "--delete-older-than 30d";
  };
  boot.loader.systemd-boot.configurationLimit = 5;

  networking = {
    hostName = "Cr01MS-32";
    networkmanager.enable = false;
    wireless.enable = false;
  };

  services.udev.extraRules = ''
    SUBSYSTEM=="usb", ATTR{idVendor}=="0bda", ATTR{idProduct}=="b812", GROUP="kvm"
  '';

  services.displayManager = {
    autoLogin = {
      enable = true;
      user = "homefox";
    };
    defaultSession = "none+fluxbox";
  };

  services.xserver.displayManager.sessionCommands = ''
    if [ "$USER" = "homefox" ]; then
      (
        sleep 5
        ${pkgs.steam}/bin/steam -silent
      ) >> "$HOME/steam-autostart.log" 2>&1 &
    fi
  '';  

  networking.useDHCP = false;
  networking.interfaces.${lanInterface} = {
    useDHCP = false;
    ipv4.addresses = [
      {
        address = lanAddress;
        prefixLength = lanPrefix;
      }
    ];
  };
  networking.defaultGateway = {
    address = lanGateway;
    interface = lanInterface;
  };
  networking.nameservers = [ 
    "127.0.0.1"
    "9.9.9.9"
  ];
  networking.firewall.interfaces.${lanInterface}.allowedTCPPorts =
    if config.services.openssh.enable
    then [ sshPort ]
    else [ ];

  cyber = {  #Really need this on CR01???
    enable = true;
    role = "student";
  };

  # Cr01 only: keep local account credentials declarative so the configured
  # password hash is authoritative after each rebuild. Other FBL hosts retain
  # their current mutableUsers policy.
  users.mutableUsers = false;

  users.users.homefox = {
    isNormalUser = true;
    description = "homefox";
    # Local/TTY/sudo password. SSH password authentication stays disabled by
    # modules/services/ssh.nix; only the crypt(3) hash is stored declaratively.
    hashedPassword = "$6$5Bm9ZYDSIhvH4gI9$5uKVHeI12NHmydVjEtEGqsiQtbe08OPX.0Pii3NKblqZMgTFzD6KeIUAY5X82SZfxj4oEyLAWyJLtnCCT.cIG0";
    extraGroups = [ "networkmanager" "wheel" ];
    packages = with pkgs; [
    ];
  };

  users.users.ollama = {
    isNormalUser = true;
    extraGroups = [ "video" "render" ];
  };

  environment.systemPackages = with pkgs; [
    smartmontools
    vulkan-tools
    #suricata-update
  ];

  system.stateVersion = "26.11";
}
