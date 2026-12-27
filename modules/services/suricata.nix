{ config, ... }:

{
  services.suricata = {
    enable = true;
    enabledSources = [
      #"et/open"
      #"stamus/lateral-local"
      #"ptrules/open"
      #"abuse.ch/sslbl-blacklist"
    ];
    settings = {
      classification-file = "${config.services.suricata.package}/etc/suricata/classification.config";
      af-packet = [
        {
          interface = config.fbl.network.interfaces.cr01Lan;
        }
      ];
      app-layer.protocols = {
        modbus.detection-enabled = "yes";
        dnp3.detection-enabled = "yes";
        enip.detection-enabled = "yes";
      };
      vars = {
        address-groups.HOME_NET = config.fbl.network.lan.cidr;
        port-groups = {
          DNP3_PORTS = "20000";
          FILE_DATA_PORTS = "[$HTTP_PORTS,110,143]";
          FTP_PORTS = "21";
          GENEVE_PORTS = "6081";
          HTTP_PORTS = toString config.fbl.ports.tcp.http;
          MODBUS_PORTS = "502";
          ORACLE_PORTS = "1521";
          SHELLCODE_PORTS = "!80";
          SSH_PORTS = toString config.fbl.ports.tcp.ssh;
          TEREDO_PORTS = "3544";
          VXLAN_PORTS = "4789";
        };
      };
    };
  };

  systemd.services.suricata-update.preStart = ''
    mkdir -p /var/lib/suricata/update/sources
    cat > /var/lib/suricata/update/sources/stamus-lateral-local.yaml <<'EOF'
    source: stamus/lateral-local
    url: file:///var/lib/suricata/local-sources/stamus-lateral-rules.tar.gz
    EOF
  '';
} 