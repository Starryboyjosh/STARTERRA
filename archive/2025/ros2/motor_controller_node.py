#!/usr/bin/env python3
import rclpy
from rclpy.node import Node
from geometry_msgs.msg import Twist
import smbus
import time
import sys

class MotorControllerNode(Node):
    def __init__(self):
        super().__init__('motor_controller_node')
        self.get_logger().info('Motor Controller Node (I2C Driver) initializing...')

        # === 1. Declare and Get All Parameters ===
        self.declare_parameter('max_motor_speed', 400)
        self.declare_parameter('motor_type', 1)
        self.declare_parameter('pluse_phase', 30)
        self.declare_parameter('pluse_line', 11)
        self.declare_parameter('deadzone', 1600)
        self.declare_parameter('inverted_motors', [2, 3])
        self.declare_parameter('cmd_vel_timeout', 0.5)

        self.MAX_SPEED = self.get_parameter('max_motor_speed').get_parameter_value().integer_value
        self.motor_type = self.get_parameter('motor_type').get_parameter_value().integer_value
        self.pluse_phase = self.get_parameter('pluse_phase').get_parameter_value().integer_value
        self.pluse_line = self.get_parameter('pluse_line').get_parameter_value().integer_value
        self.deadzone = self.get_parameter('deadzone').get_parameter_value().integer_value
        self.inverted_motors = self.get_parameter('inverted_motors').get_parameter_value().integer_array_value
        self.cmd_vel_timeout = self.get_parameter('cmd_vel_timeout').get_parameter_value().double_value

        self.get_logger().info(f"Loaded parameters: MAX_SPEED={self.MAX_SPEED}, INVERTED_MOTORS={self.inverted_motors}")

        # === 2. Initialize I2C Bus ===
        try:
            self.bus = smbus.SMBus(1)
            self.MOTOR_MODEL_ADDR = 0x26 # I2C Address of the motor driver board
            self.get_logger().info(f"Successfully connected to I2C bus at address {self.MOTOR_MODEL_ADDR}.")
        except FileNotFoundError:
            self.get_logger().error("I2C bus not found! Please ensure I2C is enabled on your Raspberry Pi.")
            sys.exit(1)

        # Register addresses from your test script
        self.MOTOR_TYPE_REG = 0x01
        self.MOTOR_DEADZONE_REG = 0x02
        self.MOTOR_PLUSELINE_REG = 0x03
        self.MOTOR_PLUSEPHASE_REG = 0x04
        self.SPEED_CONTROL_REG = 0x06

        # === 3. Configure the motor driver ===
        self.setup_motor_driver()

        # === 4. Subscriber and Watchdog Timer ===
        self.subscription = self.create_subscription(Twist, 'cmd_vel', self.cmd_vel_callback, 10)

        self.watchdog_timer = None
        if self.cmd_vel_timeout > 0:
            self.watchdog_timer = self.create_timer(self.cmd_vel_timeout, self.watchdog_callback)
            self.get_logger().info(f"Motor watchdog enabled with {self.cmd_vel_timeout}s timeout.")

    def i2c_write(self, reg, data):
        """Helper function to write data to the I2C device."""
        try:
            self.bus.write_i2c_block_data(self.MOTOR_MODEL_ADDR, reg, data)
        except IOError:
            self.get_logger().error(f"Failed to write to I2C device at {self.MOTOR_MODEL_ADDR}. Check connection.")

    def setup_motor_driver(self):
        """Sets the required parameters on the driver board using values from ROS parameters."""
        self.get_logger().info("Configuring motor driver parameters...")
        try:
            # Now using parameters instead of hardcoded values
            self.i2c_write(self.MOTOR_TYPE_REG, [self.motor_type]); time.sleep(0.1)
            self.i2c_write(self.MOTOR_PLUSEPHASE_REG, [(self.pluse_phase >> 8) & 0xFF, self.pluse_phase & 0xFF]); time.sleep(0.1)
            self.i2c_write(self.MOTOR_PLUSELINE_REG, [(self.pluse_line >> 8) & 0xFF, self.pluse_line & 0xFF]); time.sleep(0.1)
            self.i2c_write(self.MOTOR_DEADZONE_REG, [(self.deadzone >> 8) & 0xFF, self.deadzone & 0xFF]); time.sleep(0.1)
            self.get_logger().info("Motor driver configuration complete.")
        except Exception as e:
            self.get_logger().error(f"An error occurred during motor driver setup: {e}")
            sys.exit(1)

    def send_motor_speeds_raw(self, m1, m2, m3, m4):
        """Sends the raw integer speed values directly to the driver board."""
        speeds = [
            (m1 >> 8) & 0xFF, m1 & 0xFF, (m2 >> 8) & 0xFF, m2 & 0xFF,
            (m3 >> 8) & 0xFF, m3 & 0xFF, (m4 >> 8) & 0xFF, m4 & 0xFF
        ]
        self.i2c_write(self.SPEED_CONTROL_REG, speeds)

    def cmd_vel_callback(self, msg):
        """Receives Twist messages and converts them to individual motor speeds."""
        if self.watchdog_timer:
            self.watchdog_timer.reset() # Reset the safety timer

        # Differential drive kinematics
        right_speed_ratio = msg.linear.x + msg.angular.z
        left_speed_ratio = msg.linear.x - msg.angular.z

        # Clamp the speed ratios to the range [-1.0, 1.0]
        right_speed_ratio = max(min(right_speed_ratio, 1.0), -1.0)
        left_speed_ratio = max(min(left_speed_ratio, 1.0), -1.0)

        # Scale the ratios to the motor's integer speed range
        motor_speeds = {
            1: self.MAX_SPEED * right_speed_ratio, # M1: Right Front
            2: self.MAX_SPEED * left_speed_ratio,  # M2: Left Front
            3: self.MAX_SPEED * right_speed_ratio, # M3: Right Back
            4: self.MAX_SPEED * left_speed_ratio   # M4: Left Back
        }

        # Apply polarity corrections based on the 'inverted_motors' parameter
        for motor_num in self.inverted_motors:
            if motor_num in motor_speeds:
                motor_speeds[motor_num] *= -1

        # Send the final corrected speed commands to the hardware
        self.send_motor_speeds_raw(
            int(motor_speeds[1]), int(motor_speeds[2]),
            int(motor_speeds[3]), int(motor_speeds[4])
        )

    def watchdog_callback(self):
        """This function is called if no cmd_vel message is received in time."""
        self.get_logger().warn("Watchdog timed out. Stopping motors.")
        self.stop_all_motors()
        self.watchdog_timer.cancel() # Stop the timer until a new command arrives

    def stop_all_motors(self):
        """Ensures all motors are stopped."""
        self.get_logger().info('Stopping all motors.')
        self.send_motor_speeds_raw(0, 0, 0, 0)

    def destroy_node(self):
        """Overridden to ensure motors are stopped on shutdown."""
        self.stop_all_motors()
        super().destroy_node()

def main(args=None):
    rclpy.init(args=args)
    node = MotorControllerNode()
    try:
        rclpy.spin(node)
    except KeyboardInterrupt:
        node.get_logger().info("KeyboardInterrupt detected, shutting down.")
    finally:
        node.destroy_node()
        rclpy.shutdown()

if __name__ == '__main__':
    main()
