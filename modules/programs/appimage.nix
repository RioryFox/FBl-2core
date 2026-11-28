{ pkgs, ... }:

{
  programs.appimage = {
    enable = true;
    binfmt = true;

    package = pkgs.appimage-run.override {
      extraPkgs = p: [
        p.libepoxy #for FlClashX
        p.libayatana-appindicator
        p.libayatana-appindicator
        p.ayatana-ido
      ];
    };
  };
}