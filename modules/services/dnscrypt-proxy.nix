{ ... }:

{
  services.dnscrypt-proxy = {
    enable = false;
    upstreamDefaults = false;

    settings = {
      listen_addresses = [ "127.0.0.1:5300" ];
      ipv4_servers = true;
      ipv6_server = false;
      dnscrypt_servers = false;
      doh_servers=true;
      odoh_server=false;
      http3=false;
      ignore_system_dns=true;
      bootstarp_resolvers = [];
      cache=false;
      block_ipv6=false;

      server_names = [ "quad9-fbl" ];

      static.quad9-fbl.stamp = "sdns://AgMAAAAAAAAABzkuOS45LjkgsBkgdEu7dsmrBT4B4Ht-BQ5HPSD3n3vqQ1-v5DydJC8SZG5zOS5xdWFkOS5uZXQ6NDQzCi9kbnMtcXVlcnk";
    };
  };
}