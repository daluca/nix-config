{
  perSystem =
    {
      config,
      pkgs,
      ...
    }:
    {
      devShells.default = pkgs.mkShell {
        inputsFrom = with config; [
          pre-commit.devShell
          terranix.terranixConfigurations.cloud.result.devShell
        ];
        name = "nix-config";
        packages = with pkgs; [
          sops
          git-agecrypt
          just
          deploy-rs
          colmena
          secretspec
        ];
        JUST_COMMAND_COLOR = "blue";
      };
    };
}
