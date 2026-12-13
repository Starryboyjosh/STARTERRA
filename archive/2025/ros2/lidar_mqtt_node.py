#!/usr/bin/env python3

import rclpy
from rclpy.node import Node
import paho.mqtt.client as mqtt
import json
import time
import math
from sensor_msgs.msg import LaserScan
# === FIX: Import the necessary QoS classes ===
from rclpy.qos import QoSProfile, ReliabilityPolicy, HistoryPolicy

# MQTT Configuration
BROKER_HOST = "localhost"
BROKER_PORT = 1883
MQTT_OBSTACLE_TOPIC = "starerra/robot/gardener001/sensors/obstacle"

# Obstacle Detection Configuration
OBSTACLE_THRESHOLD_METERS = 0.20  # 20cm
FRONT_ARC_DEGREES = 30.0

# === FIX: Define a QoS profile that matches most sensors ===
SENSOR_QOS_PROFILE = QoSProfile(
    reliability=ReliabilityPolicy.BEST_EFFORT,
    history=HistoryPolicy.KEEP_LAST,
    depth=1
)

class LidarMqttNode(Node):
    def __init__(self):
        super().__init__('lidar_mqtt_node')
        self.get_logger().info('LIDAR Obstacle Detector Node Starting...')

        self.last_obstacle_status = None

        self.mqtt_client = mqtt.Client()
        self.mqtt_client.on_connect = self.on_mqtt_connect
        try:
            self.mqtt_client.connect(BROKER_HOST, BROKER_PORT, 60)
            self.mqtt_client.loop_start()
        except Exception as e:
            self.get_logger().error(f'MQTT connection failed: {e}')
            return

        # === FIX: Use the new QoS profile when creating the subscription ===
        self.subscription = self.create_subscription(
            LaserScan,
            '/scan',
            self.scan_callback,
            SENSOR_QOS_PROFILE) # Pass the corrected QoS profile here
        
        self.get_logger().info('Node started. Subscribed to /scan and connected to MQTT.')
        self.get_logger().info(f'Obstacle detection active for distances < {OBSTACLE_THRESHOLD_METERS}m in a {FRONT_ARC_DEGREES}-degree front arc.')

    def on_mqtt_connect(self, client, userdata, flags, rc):
        if rc == 0:
            self.get_logger().info('Successfully connected to MQTT Broker.')
        else:
            self.get_logger().error(f'Failed to connect to MQTT Broker, return code {rc}')

    def scan_callback(self, msg):
        """This function is called for every LIDAR scan."""
        try:
            # The calculation logic here is correct and does not need to change.
            num_ranges = len(msg.ranges)
            if num_ranges == 0:
                return

            center_index = num_ranges // 2
            arc_radius_indices = int((math.radians(FRONT_ARC_DEGREES) / 2.0) / msg.angle_increment)
            
            start_index = max(0, center_index - arc_radius_indices)
            end_index = min(num_ranges, center_index + arc_radius_indices)

            front_ranges = msg.ranges[start_index:end_index]
            valid_ranges = [r for r in front_ranges if r > 0 and math.isfinite(r)]

            min_distance = min(valid_ranges) if valid_ranges else float('inf')
            obstacle_detected = min_distance < OBSTACLE_THRESHOLD_METERS

            if obstacle_detected != self.last_obstacle_status:
                self.last_obstacle_status = obstacle_detected
                
                payload = {
                    "obstacle_detected": obstacle_detected,
                    "distance": round(min_distance, 3) if math.isfinite(min_distance) else -1.0,
                    "timestamp": self.get_clock().now().nanoseconds / 1e9
                }
                
                self.mqtt_client.publish(MQTT_OBSTACLE_TOPIC, json.dumps(payload))
                
                if obstacle_detected:
                    self.get_logger().warn(f'OBSTACLE DETECTED at {min_distance:.2f}m')
                else:
                    self.get_logger().info(f'Obstacle cleared. Min distance: {min_distance:.2f}m')

        except Exception as e:
            self.get_logger().error(f"Error in scan_callback: {e}")

    def destroy_node(self):
        self.get_logger().info('Shutting down node.')
        self.mqtt_client.loop_stop()
        self.mqtt_client.disconnect()
        super().destroy_node()


def main(args=None):
    rclpy.init(args=args)
    node = LidarMqttNode()
    try:
        rclpy.spin(node)
    except KeyboardInterrupt:
        pass
    finally:
        node.destroy_node()
        rclpy.shutdown()

if __name__ == '__main__':
    main()
