{ pkgs, ... }:

{
  environment.systemPackages = [ pkgs.mangohud ];

  environment.sessionVariables = {
    MANGOHUD = "1";
    MANGOHUD_CONFIG = "fps_limit=120,fps_limit_method=late";
  };
}
