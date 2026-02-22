{
  description = "marmot-cf: MDK/OpenMLS wasm startup and Cloudflare worker demo";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixpkgs-unstable";
    flake-utils.url = "github:numtide/flake-utils";
    fenix = {
      url = "github:nix-community/fenix";
      inputs.nixpkgs.follows = "nixpkgs";
    };
  };

  outputs = { self, nixpkgs, flake-utils, fenix }:
    flake-utils.lib.eachDefaultSystem (system:
      let
        pkgs = import nixpkgs {
          inherit system;
          overlays = [ fenix.overlays.default ];
        };

        rustToolchain = with fenix.packages.${system};
          combine [
            stable.rustc
            stable.cargo
            stable.rustfmt
            stable.clippy
            targets.wasm32-unknown-unknown.stable.rust-std
            targets.wasm32-wasip1.stable.rust-std
          ];
      in {
        devShells.default = pkgs.mkShell {
          packages = [
            rustToolchain
            pkgs.git
            pkgs.curl
            pkgs.jq
            pkgs.nodejs_22
            pkgs.nodePackages.wrangler
            pkgs.wasm-bindgen-cli
            pkgs.wasm-pack
            pkgs.wasmtime
            pkgs.pkg-config
            pkgs.openssl
            pkgs.llvmPackages_20.clang-unwrapped
            pkgs.llvmPackages_20.libclang
            pkgs.llvmPackages_20.llvm
          ];

          shellHook = ''
            # Use wrapped host toolchain; only add extra clang headers on Darwin.
            export CC=cc
            export CXX=c++
            if [ "$(uname -s)" = "Darwin" ]; then
              export CFLAGS="-I ${pkgs.llvmPackages_20.libclang.lib}/lib/clang/20/include/"
              export CXXFLAGS="-I ${pkgs.llvmPackages_20.libclang.lib}/lib/clang/20/include/"
            fi

            export CC_wasm32_unknown_unknown="${pkgs.llvmPackages_20.clang-unwrapped}/bin/clang-20"
            export CFLAGS_wasm32_unknown_unknown="-I ${pkgs.llvmPackages_20.libclang.lib}/lib/clang/20/include/ -Wno-macro-redefined"
            export CC_wasm32_wasip1="${pkgs.llvmPackages_20.clang-unwrapped}/bin/clang-20"
            export CFLAGS_wasm32_wasip1="-I ${pkgs.llvmPackages_20.libclang.lib}/lib/clang/20/include/ -Wno-macro-redefined"
            export CARGO_TARGET_WASM32_UNKNOWN_UNKNOWN_RUSTFLAGS='--cfg getrandom_backend="wasm_js"'

            if [ "$(uname -s)" = "Darwin" ]; then
              export AR_wasm32_unknown_unknown="${pkgs.llvmPackages_20.llvm}/bin/llvm-ar"
              export AR_wasm32_wasip1="${pkgs.llvmPackages_20.llvm}/bin/llvm-ar"
            fi

            echo "marmot-cf dev shell ready"
            echo "  rustc:    $(rustc --version)"
            echo "  cargo:    $(cargo --version)"
            echo "  wasmtime: $(wasmtime --version)"
            echo "  node:     $(node --version)"
          '';
        };
      });
}
