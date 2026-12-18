<p align="center"><img src="App/lib/assets/logo.png" width="120" alt="Starterra logo"></p>
<h1 align="center">STARTERRA</h1>
<p align="center">Gardening robot · Expotech 2025</p>

---

## About

Starterra was our robotics project for Expotech 2025 at ITEE. We built a four-wheel gardening robot with the goal of automating planting and watering.

The prototype used a Raspberry Pi 5, an ESP32, wheel encoders and a 2D LiDAR. We also developed a Flutter app for controlling the robot, editing maps and scheduling tasks.

## Prototype

<p align="center">
  <img src="Media/prototype.webp" width="260" alt="Starterra prototype outdoors">
  <img src="Media/lidar-scan.webp" width="330" alt="Live LiDAR scan visualization">
</p>
<p align="center"><sub>Starterra prototype · LiDAR scan during testing</sub></p>

## Hardware and software

| Component | Use |
| --- | --- |
| Raspberry Pi 5 | ROS 2 Jazzy, sensor integration and communication |
| ESP32 | Motor and actuator control, PS5 controller support |
| Yahboom motor controller | I2C motor control, wheel encoders and odometry |
| YDLidar and MPU6050 | LiDAR scans and IMU measurements |
| MQTT | Communication between the robot and the app |
| Flutter | Mobile interface for control, maps and scheduling |
| SLAM Toolbox | Experimental mapping configuration |

## Repository structure

| Folder | Contents |
| --- | --- |
| [App](App/) | Original Flutter application |
| [Firmware](Firmware/) | Recovered ESP32 firmware |
| [ROS2](ROS2/) | Recovered ROS 2 nodes and SLAM configurations |
| [Hardware](Hardware/) | Motor controller documentation and references |
| [Docs](Docs/) | Engineering notes and troubleshooting |
| [Evidence](Evidence/) | Terminal logs and sensor measurements |
| [Media](Media/) | Prototype photos and test recordings |

The Flutter project is in `App/`. The MQTT broker can be configured with `--dart-define=STARTERRA_MQTT_HOST=your-broker-host` (defaults to localhost).

## Project status

Starterra is no longer under active development. The original Raspberry Pi workspace was lost when the system was reimaged, so this repository contains the original Flutter app alongside recovered firmware, ROS 2 scripts and configurations.

We tested mobility and LiDAR visualization, but full autonomous navigation was not completed or verified. The recovered code does not constitute a complete buildable ROS 2 workspace, and some calibration values are inconsistent.

- [Code recovery and provenance](Docs/RECOVERY.md)
- [Hardware notes](Docs/HARDWARE.md)
- [Yahboom resources](Hardware/Yahboom/README.md)
- [LiDAR troubleshooting](Docs/YDLIDAR_JAZZY.md)
- [LiDAR startup log](Evidence/lidar-startup.txt)
- [IMU samples](Evidence/imu-samples.txt)

Thanks to everyone who worked on Starterra.
