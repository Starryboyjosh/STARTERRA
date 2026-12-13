# Copyright (c) 2025, Starterra
#
# A robust ROS 2 node for reading and publishing data from an MPU6050 IMU sensor,
# corrected for ROS 2 Jazzy and newer.
#
# Dependencies: rclpy, sensor_msgs, smbus2

import rclpy
from rclpy.node import Node
from rclpy.qos import QoSProfile, QoSReliabilityPolicy, QoSHistoryPolicy
from sensor_msgs.msg import Imu
import smbus2
import math

# --- MPU6050 Constants ---
# I2C Address
MPU6050_ADDRESS = 0x68

# Register Addresses
PWR_MGMT_1   = 0x6B
ACCEL_XOUT_H = 0x3B
ACCEL_YOUT_H = 0x3D
ACCEL_ZOUT_H = 0x3F
GYRO_XOUT_H  = 0x43
GYRO_YOUT_H  = 0x45
GYRO_ZOUT_H  = 0x47

# Default sensitivity scale factors (from datasheet)
ACCEL_SCALE_FACTOR = 16384.0  # LSB/g
GYRO_SCALE_FACTOR = 131.0      # LSB/°/s

# Standard gravity for unit conversion
STANDARD_GRAVITY = 9.80665     # m/s^2


class Mpu6050Publisher(Node):
    """
    A ROS 2 node that reads data from an MPU6050 sensor and publishes it.
    """
    def __init__(self):
        super().__init__('mpu6050_publisher_node')
        
        # --- Parameters ---
        self.declare_parameter('i2c_bus', 1)
        self.declare_parameter('device_address', MPU6050_ADDRESS)
        self.declare_parameter('publish_rate_hz', 50.0)
        self.declare_parameter('frame_id', 'imu_link')
        self.declare_parameter('debug_log', False)

        # Get parameters
        i2c_bus = self.get_parameter('i2c_bus').get_parameter_value().integer_value
        self.device_address = self.get_parameter('device_address').get_parameter_value().integer_value
        publish_rate = self.get_parameter('publish_rate_hz').get_parameter_value().double_value
        self.frame_id = self.get_parameter('frame_id').get_parameter_value().string_value
        self.debug_log = self.get_parameter('debug_log').get_parameter_value().bool_value

        self.get_logger().info(f"Initializing MPU6050 on I2C bus {i2c_bus} at address {hex(self.device_address)}...")

        # --- I2C Initialization ---
        try:
            self.bus = smbus2.SMBus(i2c_bus)
            self.bus.write_byte_data(self.device_address, PWR_MGMT_1, 0)
            self.get_logger().info("MPU6050 sensor is active.")
        except Exception as e:
            self.get_logger().fatal(f"Failed to initialize MPU6050 sensor: {e}")
            self.get_logger().fatal("Please check I2C connection, address, and permissions.")
            self.destroy_node()
            rclpy.shutdown()
            return

        # --- Publisher and Timer ---
        # Manually define the QoS profile for sensor data (replaces deprecated SensorDataQoS)
        sensor_qos_profile = QoSProfile(
            reliability=QoSReliabilityPolicy.RELIABLE,
            history=QoSHistoryPolicy.KEEP_LAST,
            depth=5
        )
        
        self.publisher_ = self.create_publisher(Imu, '/imu/data_raw', qos_profile=sensor_qos_profile)
        self.timer = self.create_timer(1.0 / publish_rate, self.read_and_publish)

    def read_raw_data(self, addr):
        """Reads two bytes from a given I2C address and combines them into a signed 16-bit integer."""
        high = self.bus.read_byte_data(self.device_address, addr)
        low = self.bus.read_byte_data(self.device_address, addr + 1)
        value = (high << 8) | low
        
        if value > 32767:
            value -= 65536
        return value

    def read_and_publish(self):
        """
        Reads sensor data, converts it to SI units, and publishes it as an Imu message.
        """
        imu_msg = Imu()
        imu_msg.header.stamp = self.get_clock().now().to_msg()
        imu_msg.header.frame_id = self.frame_id
        
        # Read and Process Accelerometer Data
        raw_accel_x = self.read_raw_data(ACCEL_XOUT_H)
        raw_accel_y = self.read_raw_data(ACCEL_YOUT_H)
        raw_accel_z = self.read_raw_data(ACCEL_ZOUT_H)
        imu_msg.linear_acceleration.x = (raw_accel_x / ACCEL_SCALE_FACTOR) * STANDARD_GRAVITY
        imu_msg.linear_acceleration.y = (raw_accel_y / ACCEL_SCALE_FACTOR) * STANDARD_GRAVITY
        imu_msg.linear_acceleration.z = (raw_accel_z / ACCEL_SCALE_FACTOR) * STANDARD_GRAVITY
        
        # Read and Process Gyroscope Data
        raw_gyro_x = self.read_raw_data(GYRO_XOUT_H)
        raw_gyro_y = self.read_raw_data(GYRO_YOUT_H)
        raw_gyro_z = self.read_raw_data(GYRO_ZOUT_H)
        imu_msg.angular_velocity.x = math.radians(raw_gyro_x / GYRO_SCALE_FACTOR)
        imu_msg.angular_velocity.y = math.radians(raw_gyro_y / GYRO_SCALE_FACTOR)
        imu_msg.angular_velocity.z = math.radians(raw_gyro_z / GYRO_SCALE_FACTOR)

        # MPU6050 does not provide orientation, so set covariance to -1 to indicate unused
        imu_msg.orientation_covariance[0] = -1.0
        
        # Publish the message
        self.publisher_.publish(imu_msg)
        
        if self.debug_log:
            self.get_logger().info(f"Publishing: accel_z={imu_msg.linear_acceleration.z:.2f}")

def main(args=None):
    rclpy.init(args=args)
    node = Mpu6050Publisher()
    try:
        rclpy.spin(node)
    except KeyboardInterrupt:
        node.get_logger().info("Keyboard interrupt detected, shutting down.")
    finally:
        node.destroy_node()
        rclpy.shutdown()

if __name__ == '__main__':
    main()
