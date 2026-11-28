{ config, ... }:

let
  prometheusPort = config.fbl.ports.tcp.prometheus;
  nodePort = config.fbl.ports.tcp.prometheusExporters;
  monitoringHost = config.fbl.network.hosts.cr01;
  familyGateway = config.fbl.network.upstream.familyGateway;
  upstreamDns = config.fbl.network.upstream.dns;
in
{
  services.prometheus = {
    enable = true;
    enableAgentMode = true;
    listenAddress = "127.0.0.1";
    port = prometheusPort;

    globalConfig = {
      scrape_interval = "15s";
      external_labels.fbl_host = "GF01WS-16";
    };

    remoteWrite = [
      {
        url = "http://${monitoringHost}:${toString prometheusPort}/api/v1/write";
      }
    ];

    scrapeConfigs = [
      {
        job_name = "gf01-node";
        static_configs = [ { targets = [ "127.0.0.1:${toString nodePort}" ]; } ];
      }
      {
        job_name = "lan-router-icmp";
        scrape_interval = "30s";
        scrape_timeout = "10s";
        metrics_path = "/probe";

        static_configs = [
          {
            targets = [ config.fbl.network.lan.gateway ];
            labels.router = "FBL-RTR01-hEXS";
          }
          {
            targets = [ upstreamDns ];
            labels.router = "FBL-GW01-Speedester";
          }
          {
            targets = [ familyGateway ];
            labels.router = "NETAC (Netis N6)";
          }
        ];

        relabel_configs = blackboxRelabel;
      }
    ];
  };

  services.prometheus.exporters.node = {
    enable = true;
    listenAddress = "127.0.0.1";
    port = nodePort;
    enabledCollectors = [ "ethtool" "softirqs" "systemd" "tcpstat" ];
    extraFlags = [ "--no-collector.mdadm" ];
  };
}
