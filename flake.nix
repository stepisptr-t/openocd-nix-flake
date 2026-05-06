{
  description = "A Nix flake for the latest OpenOCD build";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";
    openocd-src = {
      url = "github:openocd-org/openocd";
      flake = false;
    };
  };

  outputs = { self, nixpkgs, openocd-src }:
    let
      supportedSystems = [ "x86_64-linux" "aarch64-linux" "x86_64-darwin" "aarch64-darwin" ];
      forAllSystems = nixpkgs.lib.genAttrs supportedSystems;
      pkgsFor = system: import nixpkgs { inherit system; };
    in
    {
      packages = forAllSystems (system:
        let
          pkgs = pkgsFor system;
        in
        {
          default = pkgs.stdenv.mkDerivation {
            pname = "openocd";
            version = "latest";
            src = openocd-src;

            nativeBuildInputs = with pkgs; [
              autoconf
              automake
              libtool
              pkg-config
              texinfo
              which
            ];

            buildInputs = with pkgs; [
              jimtcl
              libusb1
              libusb-compat-0_1
              libftdi1
              hidapi
              libjaylink
              capstone
            ] ++ pkgs.lib.optionals pkgs.stdenv.isLinux [
              libgpiod
            ];

            preConfigure = ''
              ./bootstrap
            '';

            configureFlags = [
              "--enable-everything"
            ];

            meta = with pkgs.lib; {
              description = "Free and Open On-Chip Debugging, In-System Programming and Boundary-Scan Testing";
              homepage = "https://openocd.org/";
              license = licenses.gpl2Plus;
              maintainers = with maintainers; [ ];
              platforms = platforms.unix;
            };
          };
        });

      apps = forAllSystems (system: {
        default = {
          type = "app";
          program = "${self.packages.${system}.default}/bin/openocd";
        };
      });

      devShells = forAllSystems (system:
        let
          pkgs = pkgsFor system;
        in
        {
          default = pkgs.mkShell {
            packages = [ self.packages.${system}.default ];
          };
        });
    };
}
