{ ... }:

{
  nixpkgs.overlays = [
    (final: prev: {
      yt-dlp = prev.yt-dlp.override {
        jsRuntime = final.quickjs;
      };
    })
  ];
}