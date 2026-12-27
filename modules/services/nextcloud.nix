{ config, pkgs, ... }:

let
  cloudMount = config.fbl.storage.cloud01.mountPoint;
  cloudMount02 = config.fbl.storage.cloud02.mountPoint;
  cloud01Uuid = config.fbl.storage.cloud01.uuid;
  cloud02Uuid = config.fbl.storage.cloud02.uuid;
  nextcloudData = "${cloudMount}/nextcloud";
  nextcloudConfig = "${nextcloudData}/config";
  cloudExternal02 = "${cloudMount02}/nextcloud-external";
  movies = "${cloudMount02}/Movies";
  #adminPassFile = "/var/lib/fbl-secrets/nextcloud-admin-pass";
  address = config.fbl.network.hosts.cr01;
  familyGateway = config.fbl.network.upstream.familyGateway;
  port = config.fbl.ports.tcp.nextcloud;
  lanInterface = config.fbl.network.interfaces.cr01Lan;
in
{
  fileSystems."${cloudMount}" = {
    device = "/dev/disk/by-uuid/${cloud01Uuid}";
    fsType = "ext4";
  };

  fileSystems."${cloudMount02}" = {
    device = "/dev/disk/by-uuid/${cloud02Uuid}";
    fsType = "ext4";
  };

  systemd.tmpfiles.rules = [
    "d /var/lib/fbl-secrets 0700 root root -"
  ];

  systemd.services.nextcloud-storage-prepare = {
    description = "Prepare FBL Cloud storage for Nextcloud";
    wantedBy = [ "multi-user.target" ];
    before = [ "nextcloud-setup.service" "phpfpm-nextcloud.service" ];
    unitConfig.RequiresMountsFor = [ cloudMount cloudMount02 ];
    serviceConfig = {
      Type = "oneshot";
      RemainAfterExit = true;
    };
    script = ''
      ${pkgs.coreutils}/bin/install -d -m 0750 -o nextcloud -g nextcloud ${nextcloudData}
      ${pkgs.coreutils}/bin/install -d -m 0750 -o nextcloud -g nextcloud ${nextcloudConfig}
      ${pkgs.coreutils}/bin/install -d -m 0750 -o nextcloud -g nextcloud ${cloudExternal02}
      ${pkgs.coreutils}/bin/chown nextcloud:nextcloud ${nextcloudData} ${nextcloudConfig} ${cloudExternal02}
      
      ${pkgs.coreutils}/bin/install -d -m 0750 -o nextcloud -g nextcloud ${movies}
      ${pkgs.acl}/bin/setfacl -m u:jellyfin:--x ${cloudExternal02}
      ${pkgs.acl}/bin/setfacl -R -m u:jellyfin:rX ${movies}
      ${pkgs.findutils}/bin/find ${movies} -type d -exec ${pkgs.acl}/bin/setfacl -m d:u:jellyfin:rx {} +
    '';
  };

  services.postgresql.package = pkgs.postgresql_17; #need to upgrade to 18 or hier

  services.nextcloud = {
    enable = true;
    package = pkgs.nextcloud33; #need to upgrade to 34 or hier
    hostName = address;
    datadir = nextcloudData;
    database.createLocally = true;
    configureRedis = true;
    maxUploadSize = "20G";
    fastcgiTimeout = 900;

    extraApps = {
      inherit (pkgs.nextcloud33Packages.apps) spreed;
    };
    extraAppsEnable = true;
    appstoreEnable = true;

    config = {
      dbtype = "pgsql";
      #adminuser = "riory";
      #adminpassFile = adminPassFile;
    };

    settings = {
      trusted_domains = [
        address
        familyGateway
        "cloud.fbl.lan"
      ];
      default_phone_region = "RU";
      maintenance_window_start = 3;
      log_type = "systemd";
    };
  };

  services.redis.servers.nextcloud.settings = {
    maxmemory = "2gb";
    maxmemory-policy = "allkeys-lru";
  };

  services.nginx.virtualHosts.${address}.listen = [
    {
      addr = address;
      inherit port;
    }
  ];

  networking.firewall.interfaces.${lanInterface}.allowedTCPPorts =
    if config.services.nextcloud.enable
    then [ port ]
    else [ ];

  systemd.services.nextcloud-setup = {
    requires = [ "nextcloud-storage-prepare.service" ];
    after = [ "nextcloud-storage-prepare.service" ];
    unitConfig.RequiresMountsFor = [ cloudMount cloudMount02 ];
  };
  systemd.services."phpfpm-nextcloud" = {
    requires = [ "nextcloud-storage-prepare.service" ];
    after = [ "nextcloud-storage-prepare.service" ];
    unitConfig.RequiresMountsFor = [ cloudMount cloudMount02 ];
  };

  systemd.services.nextcloud-fbl-cloud02 = {
    description = "Register FBL_CLOUD02 in Nextcloud";
    wantedBy = [ "multi-user.target" ];
    wants = [ "nextcloud-setup.service" ];
    after = [ "nextcloud-setup.service" "nextcloud-storage-prepare.service" ];
    requires = [ "nextcloud-storage-prepare.service" ];
    unitConfig.RequiresMountsFor = [ cloudMount02 ];
    serviceConfig = {
      Type = "oneshot";
      RemainAfterExit = true;
    };
    script = ''
      OCC=/run/current-system/sw/bin/nextcloud-occ
      ${pkgs.util-linux}/bin/runuser -u nextcloud -- "$OCC" app:enable files_external >/dev/null

      if ! ${pkgs.util-linux}/bin/runuser -u nextcloud -- "$OCC" files_external:list | ${pkgs.gnugrep}/bin/grep -Fq "FBL_CLOUD02"; then
        ${pkgs.util-linux}/bin/runuser -u nextcloud -- "$OCC" files_external:create "/FBL_CLOUD02" local null::null -c datadir="${cloudExternal02}"
      fi
    '';
  };
}