<p align="center"><img src="App/lib/assets/logo.png" width="120" alt="Starterra logo"></p>
<h1 align="center">STARTERRA</h1>
<p align="center">Gardening robot · Expotech 2025</p>

## Overview

Starterra is a four-wheel gardening robot developed at ITEE for Expotech 2025. The objective was to automate planting and watering using a Raspberry Pi 5, an ESP32 and a Flutter application.

The project focused on:

- Controlling four encoder motors through a Yahboom motor driver.
- Operating a seed dispenser, water pump, drill and stepper-driven elevator.
- Calculating the robot's position and orientation from wheel encoder data.
- Integrating a 2D LiDAR and MPU6050 IMU with ROS 2 for mapping and navigation experiments.
- Sending manual controls and gardening commands from a mobile app over MQTT.

## Prototype

<p align="center">
  <img src="Media/field-test.webp" width="624" alt="Starterra driving outdoors">
</p>

<p align="center">
  <img src="Media/prototype.webp" width="220" alt="Starterra prototype">
  <img src="Media/lidar-scan.webp" width="330" alt="LiDAR scan visualization">
</p>

<p align="center"><sub>Outdoor mobility test, assembled prototype and LiDAR visualization.</sub></p>

## Motor controller integration

A large part of the project was translating the Yahboom Quad-MD motor controller's I2C protocol into code for the ESP32 (C++) and Raspberry Pi (Python/ROS 2).

The controller uses I2C address `0x26`. To control all four motors, the code writes four signed 16-bit big-endian values to register `0x06`. Motors M2 and M3 are inverted because of how the motors are mounted on the chassis.

For example, a forward command with a controller speed value of 400 is encoded as:

```text
M1        M2        M3        M4
01 90     FE 70     FE 70     01 90
```

The equivalent encoding in Python is `struct.pack(">hhhh", 400, -400, -400, 400)`.

The code also reads the high and low encoder words from registers `0x20–0x27`, combines them into signed 32-bit counts and corrects for motor polarity. The average displacement of the left and right wheels is then used to calculate distance traveled and changes in heading.

See [motor controller protocol and odometry](Docs/HARDWARE.md) and [Yahboom documentation and source examples](Hardware/Yahboom/README.md) for more detail.

## Code guide

### ESP32

The Arduino firmware is in [lidar_demo.ino](Firmware/ESP32/lidar_demo/lidar_demo.ino). It contains the robot's low-level hardware control and experimental navigation logic.

| Functions | Purpose |
| --- | --- |
| `setupMotorDriver()`, `sendMotorSpeeds()` | Configure the motor driver and send four motor commands over I2C. |
| `read_single_encoder()`, `updateOdometry()` | Read encoder counts and estimate position and heading. |
| `updateMovement()`, `updateNavigation()` | Handle manual movement and experimental target-position navigation. |
| `handleDrillCycle()`, `handleWaterCycle()`, `toggleStorage()` | Control the drill/elevator, water pump and seed dispenser. |
| `mqttCallback()`, `updateSequenceExecution()` | Receive commands and process gardening sequences. |
| `setup()`, `loop()` | Initialize peripherals, Wi-Fi, MQTT and PS5 controller support; run control logic. |

The sketch uses Arduino's Wire library, PS5Controller, AccelStepper, ESP32Servo, PubSubClient and ArduinoJson. Network details are placeholders, and this version should not be flashed or used to operate the robot without review and testing.

### Raspberry Pi 5

The Raspberry Pi ran Ubuntu 24.04 ARM64 with ROS 2 Jazzy. The Python nodes and configuration files are in [ROS2/](ROS2/).

| File | Purpose |
| --- | --- |
| [motor_controller_node.py](ROS2/motor_controller_node.py) | Converts ROS 2 `cmd_vel` messages into motor speed commands over I2C. |
| [odometry_node.py](ROS2/odometry_node.py) | Reads wheel encoders, calculates odometry and publishes `odom` and the `odom → base_link` transform. |
| [read_mpu6050.py](ROS2/read_mpu6050.py) | Reads accelerometer and gyroscope data over I2C and publishes `/imu/data_raw`. |
| [lidar_mqtt_node.py](ROS2/lidar_mqtt_node.py) | Subscribes to `/scan`, checks the front sector for nearby obstacles and publishes status over MQTT. |
| [mqtt_bridge_corrected.py](ROS2/mqtt_bridge_corrected.py) | Converts MQTT control messages into ROS commands for the experimental command bridge. |
| [mapper_params.yaml](ROS2/mapper_params.yaml) | Experimental SLAM Toolbox configuration for `/scan` and the map, odom and base_link frames. |

The motor-control and odometry implementations on the ESP32 and Pi were separate approaches explored during development. The files are not a complete ROS 2 package or integrated launch configuration.

For LiDAR setup and troubleshooting, see [YDLidar and ROS 2 Jazzy](Docs/YDLIDAR_JAZZY.md).

### Flutter app

The Flutter project is in [App/](App/). It contains the interfaces for manual control, map editing and task scheduling. Run Flutter commands from that directory. The MQTT broker host can be set with `--dart-define=STARTERRA_MQTT_HOST=your-broker-host` (defaults to localhost).

## Repository structure

| Folder | Contents |
| --- | --- |
| [App](App/) | Flutter application |
| [Firmware](Firmware/) | ESP32 firmware |
| [ROS2](ROS2/) | Raspberry Pi nodes and SLAM configuration |
| [Hardware](Hardware/) | Motor driver references |
| [Docs](Docs/) | Hardware notes, troubleshooting and source availability |
| [Evidence](Evidence/) | [LiDAR startup log](Evidence/lidar-startup.txt) and [IMU samples](Evidence/imu-samples.txt) |
| [Media](Media/) | Prototype photos and videos |

## Missing source files

The original Raspberry Pi workspace was lost when its operating system had to be reinstalled. The Flutter project was retained; the ESP32 sketch, ROS 2 scripts and configurations were recovered from development conversations. Some are drafts rather than the versions installed on the robot.

Mobility and LiDAR visualization were tested. Complete SLAM and autonomous navigation were not verified, and the motor calibration values vary between versions. See [source files and limitations](Docs/RECOVERY.md) for details.
