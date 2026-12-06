{ pkgs, ... }:

{
  programs.k3b = {
    enable = true;  
  };

  environment.systemPackages = with pkgs; [
    xorriso
    dvdplusrwtools
  ];
}