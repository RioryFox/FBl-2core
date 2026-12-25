{ ... }:

{
  programs.mangohud = {
    enable = true;

    enableSessionWide = true;

    settings = {
      fps_limit = 120;
      fps_limit_method = "late";
    };
  };
}