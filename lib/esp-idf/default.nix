{ pkgs, buildOCIEnv }:
{ toolchainImageName, toolchainDigest, toolchainSha256 }:

let
  ociEnv = buildOCIEnv {
    imageName = toolchainImageName;
    imageDigest = toolchainDigest;
    sha256 = toolchainSha256;
  };

in
pkgs.mkShell {
  nativeBuildInputs = [
    ociEnv
    (pkgs.writeShellScriptBin "idf.py" ''
      if [ -z "$IN_OCI_SHELL" ]; then
        exec oci-shell /bin/sh -c '
          export IDF_PATH_FORCE=1
          . $IDF_PATH/export.sh > /dev/null 2>&1
          exec idf.py "$@"
        ' _ "$@"
      else
        exec /opt/esp/idf/tools/idf.py "$@"
      fi
    '')
  ];
  
  # We can optionally expose IDF_PATH for the host IDE to read
  IDF_PATH = "/opt/esp/idf";
  IDF_TOOLS_PATH = "/opt/esp";
}
