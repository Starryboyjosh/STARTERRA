# Yahboom 4-channel encoder motor driver

The original controller is documented by Yahboom. This directory records the upstream references rather than presenting vendor examples as Starterra's own work.

- [Official GitHub repository](https://github.com/YahboomTechnology/4-Channel-Motor-Drive-Module)
- [Official example-code download (Annex)](https://github.com/YahboomTechnology/4-Channel-Motor-Drive-Module/blob/main/Annex_Download_Link.txt)
- [Vendor's linked source archive](https://drive.google.com/drive/folders/1Jjctfhl_Vj_keLNM1P1XkcmlmBsn3O2J?usp=sharing)
- [Control command specification](https://github.com/YahboomTechnology/4-Channel-Motor-Drive-Module/blob/main/1.Introduction/1.2%20Control%20command.pdf)
- [Raspberry Pi 5 I2C tutorial](https://github.com/YahboomTechnology/4-Channel-Motor-Drive-Module/blob/main/2.Drive%20tutorials/RPi5/Drive%20motor%20and%20read%20encoder-IIC.pdf)
- [ESP32 I2C tutorial](https://github.com/YahboomTechnology/4-Channel-Motor-Drive-Module/blob/main/2.Drive%20tutorials/ESP32/Drive%20motor%20and%20read%20encoder-IIC.pdf)
- [Original Starterra hardware protocol notes](../../Docs/HARDWARE.md)

The GitHub repository contains PDFs and an annex download link; no explicit redistribution license was found in its repository metadata or tree. Vendor example files are therefore not copied here. The exact historical vendor version used in 2025 is unknown.

Starterra-specific adaptations: motor polarity and placement, signed big-endian speed conversion, encoder decoding, differential/skid-steer odometry and ROS2 integration. See [Python controller](../../ROS2/motor_controller_node.py), [odometry](../../ROS2/odometry_node.py), and [ESP32 firmware](../../Firmware/ESP32/lidar_demo/lidar_demo.ino). These are historical recovered implementations, not vendor examples or newly tested releases.
