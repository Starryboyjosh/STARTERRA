<p align="center"><img src="App/lib/assets/logo.png" width="120" alt="Starterra logo"></p>
<h1 align="center">STARTERRA</h1>
<p align="center"><strong>2025 · A robotics project remembered</strong></p>
<p align="center">Agricultural robotics · Embedded systems · ROS 2 · Flutter</p>

---

## A small robot, a big learning experience

Starterra began as an attempt to automate planting and watering with a four-wheel gardening robot. The prototype brought together a Raspberry Pi 5, ESP32, motor controller, wheel encoders, 2D LiDAR and a mobile application. It was presented at Expotech 2025.

This repository is a memorial to that project and its development, not a maintained product or a claim of a finished autonomous robot. The original Raspberry Pi workspace was lost after the system had to be reimaged. The Flutter application survived; selected firmware, ROS 2 nodes, configurations and terminal output were recovered from historical development conversations.

## The robot in action

<p align="center">
  <img src="Media/field-test.webp" width="440" alt="Historical Starterra prototype driving through grass">
  <img src="Media/lidar-scan.webp" width="220" alt="Historical LiDAR scan visualization">
</p>

<p align="center"><sub>Outdoor mobility test · Live LiDAR scan visualization</sub></p>

These are short, muted excerpts of the original recordings, not simulated or AI-generated footage. The LiDAR clip is cropped to the visualization. Neither recording establishes completed autonomous navigation.

## What remains

| Area | Historical record |
| --- | --- |
| Flutter | Original app in `App/lib/`, with map editing, control and scheduling interfaces |
| Embedded systems | ESP32 firmware, PS5 control, actuator routines and experimental encoder-based movement |
| Motor control | Yahboom I2C protocol, signed binary encoding and four-wheel odometry |
| Perception | YDLidar and MPU6050 measurements published through ROS 2 Jazzy |
| Communication | MQTT bridges and experimental LiDAR-triggered movement |
| Mapping | SLAM Toolbox configuration experiments; completed SLAM/Nav2 navigation not established |

## Repository guide

| Folder | Contents |
| --- | --- |
| [App](App/) | Original Flutter application and platform targets |
| [Firmware](Firmware/) | Recovered ESP32 firmware |
| [ROS2](ROS2/) | Recovered Raspberry Pi nodes and SLAM parameters |
| [Hardware](Hardware/) | Yahboom motor-controller references and protocol |
| [Docs](Docs/) | Engineering notes and recovery provenance |
| [Evidence](Evidence/) | Historical terminal measurements |
| [Media](Media/) | Original demonstration excerpts |

## Explore the archive

- [Yahboom official code and tutorials](Hardware/Yahboom/README.md)
- [Recovered code and provenance](Docs/RECOVERY.md)
- [Hardware protocol and engineering notes](Docs/HARDWARE.md)
- [YDLidar Jazzy troubleshooting](Docs/YDLIDAR_JAZZY.md)
- [Historical LiDAR startup](Evidence/lidar-startup.txt)
- [Historical IMU measurements](Evidence/imu-samples.txt)

The original Flutter project is preserved in `App/`. Run Flutter commands from that directory. Its broker can be configured with `--dart-define=STARTERRA_MQTT_HOST=your-broker-host` (default localhost). The recovered ROS2 scripts and firmware are separate and are not a complete buildable ROS workspace.

## A note on preservation

The 2025 deployment cannot be reconstructed exactly. Historical code includes AI-assisted drafts, unfinished features and conflicting calibration values. Private configuration values were replaced with placeholders; raw chat exports are not included. No new hardware tests are claimed.

Thanks to the Starterra team and everyone who supported the project. The original work remains a milestone in learning how software, electronics and mechanics come together.
