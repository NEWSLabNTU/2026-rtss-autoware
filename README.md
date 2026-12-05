# 2026-rtss-autoware

The Autoware workspace of the RTSS@Work 2026 demo, "A Safety Island That Keeps Its Timing
Contract for Software-Defined Vehicles" (NEWSLabNTU/2026-rtss-work-demo, which includes this
repository as its submodule `third-party/autoware`). It overlays an installed Autoware
(2.1.0, or 1.5.0) and changes what the demo needs changed:

| package | what it changes |
| --- | --- |
| `tier4_system_launch` | Autoware's system launch without the MRM handler and MRM operators: the safety island is the only MRM path. One `system.launch.xml` per release (`launch/` 1.5.0, `launch-2.1.0/`) |
| `autoware_control_launch` (2.x), `tier4_control_launch` (1.5.0) | the control launch with the vehicle command gate the island's commands pass through |
| `availability_gate` | republishes Autoware's operation-mode availability at 100 Hz as the island's heartbeat (C++, run under SCHED_FIFO by `gate-rt`) |
| `island_restamp` | restamps the island's hazard-light command for Autoware |
| `autoware_ndt_scan_matcher` | its launch starts the GPU NDT, `cuda_ndt_matcher`, in place of Autoware's NDT, with the stock launch's arguments; `NDT_IMPL=stock` runs the stock node |
| `cuda_ndt_matcher` (submodule `src/cuda_ndt_matcher`) | [NEWSLabNTU/cuda_ndt_matcher](https://github.com/NEWSLabNTU/cuda_ndt_matcher): NDT scan matching and the initial-pose search on the GPU (Rust, CUDA) |

## Build

```bash
git submodule update --init
./build.sh                       # Autoware at /opt/autoware/2.1.0 -> install-2.1.0/
./build.sh /opt/autoware/1.5.0   # -> install-1.5.0/
source install-2.1.0/setup.bash
```

Each release gets its own `build-<ver>/`, `install-<ver>/` and `log-<ver>/`. The GPU NDT builds
on aarch64 (AGX Orin) with 2.1.0 only and needs rustup's cargo, CUDA's nvcc and
`colcon-cargo-ros2`; elsewhere the stock NDT stays. The demo builds this workspace with
`just l3 autoware-ws`, and its own packages (the takeover nodes, the island's messages) on top.
