{ ... }:

{
  nixpkgs.overlays = [
    (final: perv: {
      yt-dlp = prev.yt-dlp.override {
        jsRuntime = final.quickjs;
      };
    })
  ];
}