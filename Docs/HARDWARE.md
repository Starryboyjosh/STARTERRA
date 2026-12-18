# Hardware and binary protocol

Starterra used a Yahboom Quad-MD module at I2C address 0x26. The [official Yahboom documentation](https://www.yahboom.net/study/Quad-MD-Module) is the reference for the vendor protocol. We translated the controller protocol into C++ and Python, then adapted motor polarity and odometry to the chassis.

| Register | Purpose |
| --- | --- |
| 0x01 | Motor type |
| 0x02 | Deadzone |
| 0x03 | Encoder pulse lines |
| 0x04 | Gear reduction |
| 0x05 | Wheel diameter |
| 0x06 | Speed |
| 0x07 | PWM |
| 0x10–0x13 | Incremental encoder readings |
| 0x20–0x27 | Cumulative encoder counts (high/low pairs) |

Four signed 16-bit big-endian speeds are sent with M2 and M3 inverted. For forward speed 400 the payload is `01 90 FE 70 FE 70 01 90`; Python equivalent: `struct.pack(">hhhh", 400, -400, -400, 400)`.

Cumulative encoders combine two 16-bit words into a signed 32-bit count. Motor order: M1 front right, M2 front left, M3 rear right, M4 rear left. Left = (-M2 + M4)/2; right = (M1 - M3)/2. Odometry multiplies changes by pi * wheel_diameter / ticks_per_revolution, then derives displacement and yaw from the two sides. Later firmware used 67 mm wheels, 1550 ticks/revolution and 160 mm track width. Earlier 1320-tick calculation assumed four quadrature transitions. These settings require physical calibration.

MPU6050 address 0x68; default scale factors 16384 LSB/g and 131 LSB/(degree/s). Raw acceleration is converted to m/s² and angular velocity to rad/s. IMU messages were observed roughly 20 ms apart. Orientation covariance -1 denotes unavailable orientation.

The ESP32 drove a pump, seed servo, stepper elevator and drill. The ESP32 sketch contains the pin assignments. Its actuator and safety logic need further review and testing.

See [Yahboom source references](../Hardware/Yahboom/README.md) for the vendor's code download and platform-specific tutorials. The Starterra implementations are in [ROS2](../ROS2/) and [Firmware](../Firmware/).
