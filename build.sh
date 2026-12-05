#!/usr/bin/env bash
#
# Build this workspace on top of an installed Autoware:
#
#   ./build.sh [AUTOWARE_PREFIX] [colcon build arguments...]
#
# AUTOWARE_PREFIX defaults to $AUTOWARE_PREFIX, else /opt/autoware/2.1.0; its last path
# component is the release (2.1.0 or 1.5.0). Each release builds into its own
# build-<ver>/, install-<ver>/ and log-<ver>/ here; source install-<ver>/setup.bash.
#
# The install is isolated, not merged, and sits at this directory's top: colcon-cargo-ros2
# writes the Rust crate's ROS message patches only for crates under the workspace it
# derives from the install base (<install-base>/<package>/../..), which is this directory.
#
# The GPU NDT (src/cuda_ndt_matcher and the autoware_ndt_scan_matcher shadow) builds on
# aarch64 (the AGX Orin, CUDA_ARCH 87) with Autoware 2.1.0 only; elsewhere the stock NDT
# stays. It needs cargo (rustup), nvcc (/usr/local/cuda) and colcon-cargo-ros2 (pip).
set -eo pipefail
root="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
prefix="${AUTOWARE_PREFIX:-/opt/autoware/2.1.0}"
if [ $# -gt 0 ] && [ "${1#-}" = "$1" ]; then prefix="$1"; shift; fi
ver="$(basename "$prefix")"
[ -f "$prefix/setup.bash" ] || { echo "build.sh: no Autoware at $prefix" >&2; exit 1; }

case "$ver" in
  1.5.0) skip=(autoware_control_launch) ;;   # 1.5.0 has tier4_control_launch
  *)     skip=(tier4_control_launch) ;;      # 2.x has autoware_control_launch
esac
gpu=0
if [ "$ver" != 1.5.0 ] && [ "$(uname -m)" = aarch64 ]; then gpu=1; fi
if [ "$gpu" = 1 ]; then
  [ -f "$root/src/cuda_ndt_matcher/Cargo.toml" ] || git -C "$root" submodule update --init src/cuda_ndt_matcher
  export PATH="$HOME/.cargo/bin:/usr/local/cuda/bin:$PATH" CUDA_ARCH="${CUDA_ARCH:-87}"
  echo "build.sh: Autoware $ver: the GPU NDT (cuda_ndt_matcher, sm_$CUDA_ARCH)"
else
  skip+=(autoware_ndt_scan_matcher cuda_ndt_matcher cuda_ndt_matcher_launch)
  echo "build.sh: Autoware $ver on $(uname -m): the stock NDT"
fi

source /opt/ros/humble/setup.bash
source "$prefix/setup.bash" >/dev/null 2>&1
cd "$root"
args=(--log-base "log-$ver" build --base-paths src
      --build-base "build-$ver" --install-base "install-$ver"
      --packages-skip "${skip[@]}"
      --cmake-args -DAUTOWARE_RELEASE="$ver" -DAUTOWARE_PREFIX="$prefix")
[ "$gpu" = 1 ] && args+=(--cargo-args --release)
exec colcon "${args[@]}" "$@"
