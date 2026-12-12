{ lib, config, inputs, pkgsUnstable, ... }:

let
  httpsPort = config.fbl.ports.tcp.https;
  
  myInterface =
    if config.networking.hostName == "Cr01MS-32"
    then [ 
      config.fbl.network.interfaces.cr01Lan 
    ]

    else if config.networking.hostName == "GF01WS-16"
    then [
      config.fbl.network.interfaces.gf01Lan
      config.fbl.network.interfaces.gf01Wifi
    ]
    else throw "Unsupported FBL host for zapret2";

in {
  #imports = [
  #  (inputs.nixpkgsUnstable.outPath
  #    + "/nixos/modules/services/networking/zapret2.nix")
  #];

  networking.nftables.enable = true;
  documentation.nixos.checkRedirects = false;

  services.zapret2 = {
    enable = true;
    package = pkgsUnstable.zapret2;

    firewall = {
      configureAutomatically = true;
      interfaces =  myInterface ;

      tcpPorts = [ httpsPort ];
      udpPorts = [ 443 ];

      maxPackets = 16;
      queue = 200;
    };

    profiles = {
      warp-api = {
        priority = 40;

        hosts.include = [
          "api.cloudflareclient.com"
        ];

        parameters = [
          "--filter-tcp=443"
          "--payload=tls_client_hello"
          "--lua-desync=fake:blob=fake_default_http:tcp_ts=-600000:repeats=6"
        ];
      };
      
      quic = {
        priority = 50;

        hosts.include = [
          "youtube.com"
          "youtu.be"
          "googlevideo.com"
        ];

        parameters = [
          "--filter-udp=443"
          "--payload=quic_initial"
          "--lua-desync=fake:blob=fake_default_quic:badsum:repeats=6"
        ];
      };

      https = {
        priority = 10;

        hosts.include = [
          "youtube.com"
          "youtu.be"
          "googlevideo.com"
          "ytimg.com"
          "youtubei.googleapis.com"
          "yt3.ggpht.com"

          "discord.com"
          "discord.gg"
          "discordapp.com"
          "discordapp.net"
          "discord.media"
        ];

        parameters = [
          "--filter-tcp=${toString httpsPort}"
          "--payload=tls_client_hello"
          "--lua-desync=fake:blob=fake_default_tls:tcp_ts=-1000:repeats=6"
          "--lua-desync=fakedsplit:pos=1,midsld:tcp_ts=-1000"
        ];
      };
    };
  };
}
