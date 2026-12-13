#!/usr/bin/env python3
import rclpy
from rclpy.node import Node
import math
import smbus
import sys

from nav_msgs.msg import Odometry
from geometry_msgs.msg import TransformStamped
from tf2_ros import TransformBroadcaster

# I2C constants
MOTOR_MODEL_ADDR = 0x26
READ_ALLHIGH_M1_REG = 0x20; READ_ALLLOW_M1_REG = 0x21
READ_ALLHIGH_M2_REG = 0x22; READ_ALLLOW_M2_REG = 0x23
READ_ALLHIGH_M3_REG = 0x24; READ_ALLLOW_M3_REG = 0x25
READ_ALLHIGH_M4_REG = 0x26; READ_ALLLOW_M4_REG = 0x27

def quaternion_from_euler(roll, pitch, yaw):
    cy = math.cos(yaw * 0.5); sy = math.sin(yaw * 0.5)
    cp = math.cos(pitch * 0.5); sp = math.sin(pitch * 0.5)
    cr = math.cos(roll * 0.5); sr = math.sin(roll * 0.5)
    q = [0.0] * 4
    q[0] = sr * cp * cy - cr * sp * sy
    q[1] = cr * sp * cy + sr * cp * sy
    q[2] = cr * cp * sy - sr * sp * cy
    q[3] = cr * cp * cy + sr * sp * sy
    return q

class OdometryNode(Node):
    def __init__(self):
        super().__init__('odometry_publisher')
        self.get_logger().info('Odometry Node for Yahboom I2C Driver Initializing...')

        # === 1. Declare and Get All Parameters ===
        self.declare_parameter('track_width', 0.16)
        self.declare_parameter('wheel_diameter', 0.067)
        self.declare_parameter('ticks_per_revolution', 1550.0)
        self.declare_parameter('inverted_encoders', [2, 3])
        self.declare_parameter('odom_frame_id', 'odom')
        self.declare_parameter('base_frame_id', 'base_link')

        self.TRACK_WIDTH = self.get_parameter('track_width').get_parameter_value().double_value
        self.WHEEL_DIAMETER = self.get_parameter('wheel_diameter').get_parameter_value().double_value
        self.TICKS_PER_REVOLUTION = self.get_parameter('ticks_per_revolution').get_parameter_value().double_value
        self.inverted_encoders = self.get_parameter('inverted_encoders').get_parameter_value().integer_array_value
        self.odom_frame_id = self.get_parameter('odom_frame_id').get_parameter_value().string_value
        self.base_frame_id = self.get_parameter('base_frame_id').get_parameter_value().string_value
        
        self.get_logger().info(f"Loaded parameters: TICKS_PER_REV={self.TICKS_PER_REVOLUTION}, WHEEL_DIAMETER={self.WHEEL_DIAMETER}, TRACK_WIDTH={self.TRACK_WIDTH}")

        # === 2. Initialize I2C Bus ===
        try:
            self.bus = smbus.SMBus(1)
            self.get_logger().info('I2C bus initialized successfully.')
        except FileNotFoundError:
            self.get_logger().error("Critical Error! I2C bus not found. Ensure I2C is enabled.")
            sys.exit(1)

        # --- Calculation of constants ---
        self.DISTANCE_PER_TICK = (math.pi * self.WHEEL_DIAMETER) / self.TICKS_PER_REVOLUTION

        # --- Publishers ---
        self.odom_pub = self.create_publisher(Odometry, 'odom', 10)
        self.tf_broadcaster = TransformBroadcaster(self)

        # --- State Variables ---
        self.x, self.y, self.theta = 0.0, 0.0, 0.0
        self.last_ticks_m1, self.last_ticks_m2, self.last_ticks_m3, self.last_ticks_m4 = self.read_encoders()
        self.last_time = self.get_clock().now()

        # --- Timer to run periodically ---
        self.timer = self.create_timer(0.05, self.update_odometry) # 20 Hz frequency
        self.get_logger().info('Odometry publisher is ready.')

    def read_encoders(self):
        """Reads all 4 32-bit encoder counters from the I2C driver."""
        encoders = [0] * 4
        regs = [
            (READ_ALLHIGH_M1_REG, READ_ALLLOW_M1_REG), (READ_ALLHIGH_M2_REG, READ_ALLLOW_M2_REG),
            (READ_ALLHIGH_M3_REG, READ_ALLLOW_M3_REG), (READ_ALLHIGH_M4_REG, READ_ALLLOW_M4_REG)
        ]
        for i, (high_reg, low_reg) in enumerate(regs):
            try:
                high_buf = self.bus.read_i2c_block_data(MOTOR_MODEL_ADDR, high_reg, 2)
                low_buf = self.bus.read_i2c_block_data(MOTOR_MODEL_ADDR, low_reg, 2)
                high_val = (high_buf[0] << 8) | high_buf[1]
                low_val = (low_buf[0] << 8) | low_buf[1]
                encoder_val = (high_val << 16) | low_val
                # Convert from 32-bit unsigned to 32-bit signed
                if encoder_val >= 0x80000000:
                    encoder_val -= 0x100000000
                encoders[i] = encoder_val
            except IOError:
                self.get_logger().warn(f"I2C read error on motor M{i+1}. Using last known value.")
                encoders[i] = getattr(self, f'last_ticks_m{i+1}')
        return encoders

    def update_odometry(self):
        current_time = self.get_clock().now()
        dt_nanoseconds = (current_time - self.last_time).nanoseconds
        dt = dt_nanoseconds / 1e9 if dt_nanoseconds > 0 else 1e-9 # Avoid division by zero

        ticks_m1, ticks_m2, ticks_m3, ticks_m4 = self.read_encoders()

        delta_ticks = {
            1: ticks_m1 - self.last_ticks_m1,
            2: ticks_m2 - self.last_ticks_m2,
            3: ticks_m3 - self.last_ticks_m3,
            4: ticks_m4 - self.last_ticks_m4
        }
        
        # Apply polarity corrections based on the 'inverted_encoders' parameter
        for encoder_num in self.inverted_encoders:
             if encoder_num in delta_ticks:
                delta_ticks[encoder_num] *= -1

        # Average the ticks for each side
        delta_ticks_left = (delta_ticks[2] + delta_ticks[4]) / 2.0
        delta_ticks_right = (delta_ticks[1] + delta_ticks[3]) / 2.0

        dist_left = delta_ticks_left * self.DISTANCE_PER_TICK
        dist_right = delta_ticks_right * self.DISTANCE_PER_TICK

        delta_s = (dist_right + dist_left) / 2.0
        delta_theta = (dist_right - dist_left) / self.TRACK_WIDTH

        self.x += delta_s * math.cos(self.theta + delta_theta / 2.0)
        self.y += delta_s * math.sin(self.theta + delta_theta / 2.0)
        self.theta += delta_theta

        vx = delta_s / dt
        vth = delta_theta / dt

        # Publish the Transform (TF) and Odometry message
        q = quaternion_from_euler(0, 0, self.theta)
        
        t = TransformStamped()
        t.header.stamp = current_time.to_msg()
        t.header.frame_id = self.odom_frame_id
        t.child_frame_id = self.base_frame_id
        t.transform.translation.x = self.x
        t.transform.translation.y = self.y
        t.transform.rotation.x = q[0]
        t.transform.rotation.y = q[1]
        t.transform.rotation.z = q[2]
        t.transform.rotation.w = q[3]
        self.tf_broadcaster.sendTransform(t)

        odom_msg = Odometry()
        odom_msg.header = t.header
        odom_msg.child_frame_id = t.child_frame_id
        odom_msg.pose.pose.position.x = self.x
        odom_msg.pose.pose.position.y = self.y
        odom_msg.pose.pose.orientation = t.transform.rotation
        odom_msg.twist.twist.linear.x = vx
        odom_msg.twist.twist.angular.z = vth
        self.odom_pub.publish(odom_msg)

        # Store current values for the next iteration
        self.last_time = current_time
        self.last_ticks_m1, self.last_ticks_m2, self.last_ticks_m3, self.last_ticks_m4 = ticks_m1, ticks_m2, ticks_m3, ticks_m4

def main(args=None):
    rclpy.init(args=args)
    node = OdometryNode()
    rclpy.spin(node)
    node.destroy_node()
    rclpy.shutdown()

if __name__ == '__main__':
    main()
