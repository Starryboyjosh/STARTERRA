#!/usr/bin/env python3

import rclpy
from rclpy.node import Node
import paho.mqtt.client as mqtt
import json
import time
from std_msgs.msg import String

# MQTT Configuration
BROKER_HOST = "localhost"  # Connect to the local broker on the Pi
BROKER_PORT = 1883

# TOPICS
MQTT_MANUAL_CONTROL = "starerra/robot/gardener001/control/manual"
MQTT_EXECUTE_COMMAND = "starerra/robot/gardener001/commands/execute"
MQTT_TASK_FEEDBACK = "starerra/robot/gardener001/status/task_feedback"
MQTT_CONNECTION_STATUS = "starerra/robot/gardener001/status/connection"

# ROS 2 Topics
ROS_CMD_TOPIC = "/robot/control/cmd"

class MqttBridgeNode(Node):
    def __init__(self):
        super().__init__('mqtt_bridge_node')
        self.get_logger().info('STARTING MQTT BRIDGE - CORRECTED VERSION')
        self.get_logger().info('Using topic structure: starerra/robot/gardener001/...')
        self.get_logger().info('Navigation commands will be forwarded to ESP32')

        # ROS 2 Publisher
        self.ros_cmd_publisher = self.create_publisher(String, ROS_CMD_TOPIC, 10)

        # MQTT Client
        self.mqtt_client = mqtt.Client()
        self.mqtt_client.on_connect = self.on_mqtt_connect
        self.mqtt_client.on_message = self.on_mqtt_message

        try:
            self.mqtt_client.connect(BROKER_HOST, BROKER_PORT, 60)
            self.mqtt_client.loop_start()
            self.get_logger().info('MQTT BROKER READY')
        except Exception as e:
            self.get_logger().error(f'MQTT BROKER FAILED: {e}')
            return

        self.get_logger().info('WAITING FOR FLUTTER APP...')

    def on_mqtt_connect(self, client, userdata, flags, rc):
        if rc == 0:
            self.get_logger().info('MQTT BROKER CONNECTED - Listening for Flutter app')
            # Subscribe to all command topics
            client.subscribe(MQTT_MANUAL_CONTROL)
            client.subscribe(MQTT_EXECUTE_COMMAND)
            client.subscribe(MQTT_CONNECTION_STATUS)
            self.get_logger().info('Subscribed to MQTT topics:')
            self.get_logger().info(f'  - {MQTT_MANUAL_CONTROL}')
            self.get_logger().info(f'  - {MQTT_EXECUTE_COMMAND}')
            self.get_logger().info(f'  - {MQTT_CONNECTION_STATUS}')
        else:
            self.get_logger().error(f'Failed to connect to MQTT Broker, return code {rc}')

    def on_mqtt_message(self, client, userdata, msg):
        try:
            payload = msg.payload.decode('utf-8')
            data = json.loads(payload)
            self.get_logger().info('RECEIVED on %s: %s' % (msg.topic, payload))

            # Handle manual control (pass-through to ROS)
            if msg.topic == MQTT_MANUAL_CONTROL:
                direction = data.get('direction', 'stop')
                ros_command = f"motors:set_target:{direction}"
                self._send_to_ros(ros_command)
                self.get_logger().info(f'MANUAL CONTROL: {direction}')

            # Handle execute commands - CORRECTED VERSION
            elif msg.topic == MQTT_EXECUTE_COMMAND:
                action = data.get('action', '')
                params = data.get('params', {})
                task_id = data.get('task_id', 'unknown')

                # === CRITICAL FIX: Only handle specific ROS commands ===
                # Let ESP32 handle navigation, gardening, and other commands directly
                ros_only_commands = {
                    'emergency_stop': 'motors:e_stop',
                    'set_speed': f"motors:set_speed:{params.get('level', 0)}",
                    'toggle_rough_terrain': 'motors:rough_terrain:toggle',
                }
                
                if action in ros_only_commands:
                    # Send to ROS
                    self._send_to_ros(ros_only_commands[action])
                    self.get_logger().info('EXECUTE COMMAND (to ROS): %s -> %s' % (action, ros_only_commands[action]))
                else:
                    # All other commands go to ESP32 directly via MQTT
                    self.get_logger().info('COMMAND FOR ESP32: %s with params %s' % (action, params))
                    
                    # Send immediate feedback that command was received
                    feedback = {
                        'task_id': task_id,
                        'status': 'received',
                        'message': f'Command {action} forwarded to ESP32',
                        'timestamp': time.time()
                    }
                    self.mqtt_client.publish(MQTT_TASK_FEEDBACK, json.dumps(feedback))

            # Handle connection status
            elif msg.topic == MQTT_CONNECTION_STATUS:
                client_id = data.get('client_id', 'unknown')
                status = data.get('status', 'unknown')
                self.get_logger().info(f'CLIENT {client_id} {status.upper()}')

        except Exception as e:
            self.get_logger().error('MQTT MESSAGE ERROR: %s' % e)

    def _send_to_ros(self, command):
        # Create and publish the ROS message
        ros_msg = String()
        ros_msg.data = command
        self.ros_cmd_publisher.publish(ros_msg)
        self.get_logger().info('SENT TO ROS: %s' % command)
        
        # Send immediate feedback back to the app
        feedback = {
            'task_id': 'immediate',
            'status': 'executing',
            'message': f'Executing: {command}',
            'timestamp': time.time()
        }
        self.mqtt_client.publish(MQTT_TASK_FEEDBACK, json.dumps(feedback))


def main(args=None):
    rclpy.init(args=args)
    node = MqttBridgeNode()
    try:
        rclpy.spin(node)
    except KeyboardInterrupt:
        pass
    finally:
        node.destroy_node()
        rclpy.shutdown()

if __name__ == '__main__':
    main()
