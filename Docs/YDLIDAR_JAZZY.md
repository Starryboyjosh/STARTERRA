# YDLidar / ROS 2 Jazzy recovery

Historical platform: Raspberry Pi 5, Ubuntu 24.04 LTS ARM64, ROS 2 Jazzy. The sensor was described as YDLidar X3; SDK identified S2PRO. The exact physical-model discrepancy is unresolved.

The [October 11 startup excerpt](../Evidence/lidar-startup.txt) records ROS driver 1.0.1, SDK 1.2.19, /dev/ttyUSB0 at 115200 baud, firmware 3.2, hardware revision 2, 3.00K sample rate and successful scan startup. Attempts at 230400 and an earlier 115200 attempt failed. Logs do not isolate one root cause. Exact successful YAML and driver commit are missing.

| Symptom | Historical finding |
| --- | --- |
| C++ declare_parameter overload mismatch | Typed declarations proposed; later build followed a recommendation to use the driver's humble branch. Commit unknown. |
| SDK CMake package missing | Inspect SDK installation and CMake config/prefix. |
| /dev/ydlidar unavailable | Successful run used /dev/ttyUSB0; use appropriate serial permissions, not world-writable devices. |
| Scan subscriber reliability mismatch | Recovered node uses BEST_EFFORT, KEEP_LAST depth 1. |
| RViz message drops | Static transform laser_frame differed from actual scan laser_link; plausible TF mismatch. |
| No /map | Lifecycle activation and TF should be checked; successful mapping not established. |

Actual scan excerpt: angle_min -3.14159274, angle_max 3.14159274, angle_increment 0.01098459, scan_time 0.19073699, range_min 0.01, range_max 12.0, frame_id laser_link. These are message settings, not certified specifications.

References: [YDLidar ROS 2 driver](https://github.com/YDLIDAR/ydlidar_ros2_driver), [YDLidar SDK](https://github.com/YDLIDAR/YDLidar-SDK). Validate parameters and TF rather than assuming a current branch matches the 2025 state.
