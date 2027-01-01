{
  description = "Saltic development and release environment";

  inputs.nixpkgs.url = "github:NixOS/nixpkgs/nixos-25.11";

  outputs = { nixpkgs, ... }:
    let
      systems = [ "x86_64-linux" ];
      forAllSystems = nixpkgs.lib.genAttrs systems;
    in {
      devShells = forAllSystems (system:
        let
          pkgs = import nixpkgs { inherit system; };
          common = with pkgs; [
            bash
            coreutils
            diffutils
            gawk
            git
            gnugrep
            gnused
            gnutar
            gzip
            just
            qemu
          ];
          shellWith = packages: pkgs.mkShell {
            hardeningDisable = [ "all" ];
            inherit packages;
          };
        in {
          # Ассемблера RISC-V нет в кэше Nix — он собирается из исходников; нужен случаю rva23.
          default = shellWith (common ++ [ pkgs.pkgsCross.riscv32-embedded.buildPackages.binutils ]);
          # global-check с SALTIC_WITHOUT="rv32i rv64" (ZEP-472)
          without-riscv = shellWith common;
        });
    };
}
