# 2025 recovery archive

A selective historical archive, not the final lost source tree. All listed paths are relative to the repository root. Files were extracted from recovered 2025 development conversations. AI-assisted proposals are not represented as tested releases.

| Archived file | Provenance and status |
| --- | --- |
| Firmware/ESP32/lidar_demo/lidar_demo.ino | Obstacle-control transcript, lines 1025–2481; full AI-assisted proposed integration; private settings replaced; unverified deployment |
| ROS2/lidar_mqtt_node.py | Same transcript, lines 901–1019; user supplied as code used; conversational prefix removed |
| ROS2/mqtt_bridge_corrected.py | Same transcript, lines 250–393; AI-assisted routing proposal |
| ROS2/motor_controller_node.py | Gemini motor/odometry transcript, lines 2770–2918; proposed parameterized controller |
| ROS2/odometry_node.py | Same transcript, lines 2927–3098; proposed parameterized odometry |
| ROS2/read_mpu6050.py | Gemini IMU transcript, lines 1045–1181; proposed Jazzy import correction |
| ROS2/mapper_params.yaml | Gemini SLAM transcript, lines 3132–3156; historical experimental configuration |
| Evidence/lidar-startup.txt | October 11, 2025 terminal output; device serial and thread identifier omitted |
| Evidence/imu-samples.txt | September 14, 2025 terminal output; two consecutive samples |

## Limitations

- The exact successful YDLidar YAML and driver commit are missing.
- Motor calibration values differ across iterations (1320 vs 1550 ticks/revolution; 160 vs example 280 mm track width).
- Real scan/IMU messages and reported odometry visualization establish component operation, not completed mapping, sensor fusion, Nav2 or obstacle stop/resume.
- Proposed firmware's obstacle callback cancels obstacle mode via e_stop(); status is published only on changes, with no freshness watchdog. Do not operate machinery with this firmware.
- The bridge acknowledges receipt without confirmation of physical execution. Historical topic prefix `starerra` is intentionally preserved.
- No package manifests or full workspace are implied. Source may contain bugs, outdated APIs or transcription artifacts. No new compilation or hardware validation is claimed.
- Vendor code is linked rather than redistributed; redistribution terms were not verified.

## Privacy

Private Wi-Fi names/passwords, broker address and controller MAC were replaced with placeholders. Device serial and thread identifier were omitted from the selected log. Raw chat exports and unrelated personal content were excluded. The Flutter broker is configurable; the original application is preserved under App/. These changes do not erase earlier Git history or copies; rotate any previously exposed secrets and review historical commits and binary assets before public release. Repository visibility is unchanged.
