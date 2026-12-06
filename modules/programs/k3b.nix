{ pkgs, ... }:

{
  programs.k3 = {
    enable = true;  
  };

  enviroment.systemPackages = with pkgs; [
    xorriso
    dvdplusrwtools
  ];
}