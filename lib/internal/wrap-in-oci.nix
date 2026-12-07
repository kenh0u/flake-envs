# A command wrapper that transparently re-executes the command inside the
# OCI toolchain container (via `oci-shell` from buildOCIEnv) when called on
# the host, and runs the in-container (or host-side fallback) binary
# directly when already inside the container.
#
# Shared by the west wrappers (Zephyr, NCS) and the idf.py wrapper (ESP-IDF).
{ pkgs }:
{
  # Binary name to install, and the command name executed in the container.
  name,
  # Shell fragment run inside the container before exec'ing the command
  # (environment setup specific to the toolchain image).
  containerSetup,
  # Absolute path of the binary to exec when already inside the container.
  fallback,
}:
pkgs.writeShellScriptBin name ''
  if [ -z "$IN_OCI_SHELL" ]; then
    exec oci-shell /bin/sh -c '
      ${containerSetup}
      exec ${name} "$@"
    ' _ "$@"
  else
    exec ${fallback} "$@"
  fi
''
