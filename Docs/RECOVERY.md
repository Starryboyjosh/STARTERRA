# Source files and limitations

The Raspberry Pi workspace was lost when the operating system was reinstalled. The Flutter app was retained. The other files below were recovered from development conversations, including some AI-assisted drafts rather than the deployed versions.

| File | Source |
| --- | --- |
| [lidar_demo.ino](../Firmware/ESP32/lidar_demo/lidar_demo.ino) | ESP32 obstacle-control integration draft (conversation lines 1025–2481); deployment unverified |
| [lidar_mqtt_node.py](../ROS2/lidar_mqtt_node.py) | LiDAR node supplied as code used in development (lines 901–1019) |
| [mqtt_bridge_corrected.py](../ROS2/mqtt_bridge_corrected.py) | MQTT routing draft (lines 250–393) |
| [motor_controller_node.py](../ROS2/motor_controller_node.py) | Parameterized motor controller draft (lines 2770–2918) |
| [odometry_node.py](../ROS2/odometry_node.py) | Parameterized odometry draft (lines 2927–3098) |
| [read_mpu6050.py](../ROS2/read_mpu6050.py) | MPU6050 node with proposed Jazzy import corrections (lines 1045–1181) |
| [mapper_params.yaml](../ROS2/mapper_params.yaml) | Experimental SLAM configuration (lines 3132–3156) |
| [lidar-startup.txt](../Evidence/lidar-startup.txt) | October 11, 2025 terminal output |
| [imu-samples.txt](../Evidence/imu-samples.txt) | September 14, 2025 IMU measurements |

## What needs verification

- The working YDLidar YAML and exact driver commit are missing.
- Motor calibration values vary between versions: 1320 or 1550 ticks/revolution and different track widths.
- Scan and IMU messages were obtained, and odometry visualization was reported. Completed mapping, sensor fusion, Nav2 and obstacle stop/resume were not verified.
- The ESP32 obstacle callback calls `e_stop()`, which cancels obstacle mode. Obstacle messages are only published when status changes, with no freshness watchdog. Do not use this sketch to operate machinery without fixing and testing it.
- MQTT feedback acknowledges the command but does not confirm physical execution. The existing `starerra` topic prefix is retained.
- Full ROS 2 package files and launch configurations are missing. The recovered files have not been recompiled or hardware-tested.

## Configuration and dependencies

Wi-Fi names/passwords, broker address and controller MAC were replaced with placeholders in the ESP32 code. Device identifiers were removed from the selected log. Raw conversation exports are not included. Vendor examples are linked rather than copied because their redistribution terms were not verified.
