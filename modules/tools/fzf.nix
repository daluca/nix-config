{ withSystem, ... }:

{
  flake.overlays.fzf-preview =
    _final: prev:
    withSystem prev.stdenv.hostPlatform.system (
      { inputs', ... }: {
        inherit (inputs'.fzf-preview.packages) fzf-preview;
      }
    );

  flake.homeModules.fzf =
    {
      config,
      lib,
      pkgs,
      ...
    }:
    {
      programs.fzf = {
        enable = true;
        enableBashIntegration = false;
        defaultCommand = "${lib.getExe config.programs.fd.package} --type file";
        defaultOptions = [
          "--style full"
          "--tmux center,60%,border-native"
        ];
        fileWidget.command = "${lib.getExe config.programs.fd.package} --type file";
        fileWidget.options = [
          "--preview '${lib.getExe pkgs.fzf-preview} {}'"
          "--bind 'focus:transform-header:${lib.getExe pkgs.file} --brief {}'"
          "--tmux center,80%,border-native"
          "--exit-0"
        ];
        changeDirWidget.command = "${lib.getExe config.programs.fd.package} --type directory";
        changeDirWidget.options = [
          "--preview '${lib.getExe pkgs.tree} -C {}'"
          "--tmux center,80%,border-native"
          "--select-1"
          "--exit-0"
        ];
      };

      catppuccin.fzf.enable = true;
    };
}
