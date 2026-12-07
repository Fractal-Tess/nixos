final: prev:
let
  version = "1.1.1";
  buildNumber = "12977";
  buildCommit = "1579b02";
in
{
  llama-cpp-cuda =
    (prev.llama-cpp.override {
      cudaSupport = true;
      cudaPackages = final.cudaPackages;
      # nixpkgs builds the llama.cpp web UI with `nodejs_latest`, which is node 26
      # on recent revisions. Binary caches lag freshly bumped nodejs majors, so
      # every llama.cpp build would drag a full V8 compile along with it.
      # nodejs_22 is already in the system closure and satisfies the UI's
      # engine floor (vite: ^20.19.0 || >=22.12.0).
      nodejs_latest = final.nodejs_22;
    }).overrideAttrs
      (old: {
        inherit version;
        src = prev.fetchFromGitHub {
          owner = "ggml-org";
          repo = "llama.cpp";
          tag = "v${version}";
          hash = "sha256-TbaztJwADE4M3BsdAQ/tz44UuzHWDRU6uWZWInzjgLw=";
        };
        npmDepsHash = "sha256-ogXf1Ay3TnCLbkMcXVHdZhxL3PzJdlMT+RyXpcy/Qrw=";
        preConfigure = ''
          pushd ${old.npmRoot}
          LLAMA_BUILD_NUMBER=${buildNumber} npm run build
          popd
        '';
        # The pinned tag's test suite downloads models, which the build
        # sandbox cannot do.
        doCheck = false;
        cmakeFlags =
          let
            replacedFlags = [
              "CMAKE_CUDA_ARCHITECTURES"
              "LLAMA_BUILD_NUMBER"
              "LLAMA_BUILD_COMMIT"
            ];
            keepFlag = flag: !(final.lib.any (name: final.lib.hasPrefix "-D${name}:" flag) replacedFlags);
          in
          (builtins.filter keepFlag old.cmakeFlags)
          ++ [
            (final.lib.cmakeFeature "CMAKE_CUDA_ARCHITECTURES" "86")
            (final.lib.cmakeFeature "LLAMA_BUILD_NUMBER" buildNumber)
            (final.lib.cmakeFeature "LLAMA_BUILD_COMMIT" buildCommit)
          ];
      });
}
