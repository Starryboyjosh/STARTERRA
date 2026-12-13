<p align="center"><img src="lib/assets/logo.png" width="120" alt="Starterra logo"></p>
<h1 align="center">STARTERRA</h1>
<p align="center"><strong>2025 · A robotics project remembered</strong></p>
<p align="center">Agricultural robotics · Embedded systems · ROS 2 · Flutter</p>

---

## A small robot, a big learning experience

Starterra began as an attempt to automate planting and watering with a four-wheel gardening robot. The prototype brought together a Raspberry Pi 5, ESP32, motor controller, wheel encoders, 2D LiDAR and a mobile application. It was presented at Expotech 2025.

This repository is a memorial to that project and its development, not a maintained product or a claim of a finished autonomous robot. The original Raspberry Pi workspace was lost after the system had to be reimaged. The Flutter application survived; selected firmware, ROS 2 nodes, configurations and terminal output were recovered from historical development conversations.

## What remains

| Area | Historical record |
| --- | --- |
| Flutter | Original app in `lib/`, with map editing, control and scheduling interfaces |
| Embedded systems | ESP32 firmware, PS5 control, actuator routines and experimental encoder-based movement |
| Motor control | Yahboom I2C protocol, signed binary encoding and four-wheel odometry |
| Perception | YDLidar and MPU6050 measurements published through ROS 2 Jazzy |
| Communication | MQTT bridges and experimental LiDAR-triggered movement |
| Mapping | SLAM Toolbox configuration experiments; completed SLAM/Nav2 navigation not established |

## Explore the archive

- [Recovered code and provenance](archive/2025/README.md)
- [Hardware protocol and engineering notes](archive/2025/HARDWARE.md)
- [YDLidar Jazzy troubleshooting](archive/2025/YDLIDAR_JAZZY.md)
- [Historical LiDAR startup](archive/2025/evidence/lidar-startup.txt)
- [Historical IMU measurements](archive/2025/evidence/imu-samples.txt)

The original Flutter project remains at the repository root. Its broker can be configured with `--dart-define=STARTERRA_MQTT_HOST=your-broker-host` (default localhost). The archive is separate and is not a complete buildable ROS workspace.

## A note on preservation

The 2025 deployment cannot be reconstructed exactly. Historical code includes AI-assisted drafts, unfinished features and conflicting calibration values. Private configuration values were replaced with placeholders; raw chat exports are not included. No new hardware tests are claimed.

Thanks to the Starterra team and everyone who supported the project. The original work remains a milestone in learning how software, electronics and mechanics come together.
