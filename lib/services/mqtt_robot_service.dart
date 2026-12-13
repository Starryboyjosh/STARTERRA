import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:mqtt_client/mqtt_client.dart';
import 'package:mqtt_client/mqtt_server_client.dart';

enum RobotConnectionState { disconnected, connected, error, connecting }

class MQTTRobotService extends ChangeNotifier {
  late MqttServerClient _client;
  bool _isConnecting = false;

  // --- CONFIGURATION ---
  // IMPORTANT: You MUST change this IP to match your Raspberry Pi's current IP address.
  // Find it on the Pi by running: hostname -I
  final String _brokerAddress = const String.fromEnvironment(
    'STARTERRA_MQTT_HOST', defaultValue: 'localhost');
  final int _port = 1883;
  // ---

  // --- PROPERTIES (Unchanged) ---
  final String _clientIdentifier =
      'flutter_app_${DateTime.now().millisecondsSinceEpoch}';
  final String _robotId = 'gardener001';

  late final String _topicManualControl;
  late final String _topicExecuteCommand;
  late final String _topicTaskFeedback;
  late final String _topicConnectionStatus;

  ValueNotifier<RobotConnectionState> connectionState =
      ValueNotifier(RobotConnectionState.disconnected);
  ValueNotifier<String> lastTaskFeedback = ValueNotifier('Initializing...');
  ValueNotifier<Map<String, dynamic>> robotPose = ValueNotifier({
    'x': 0.0,
    'y': 0.0,
    'theta': 0.0,
    'navigating': false,
    'demo_active': false,
    'progress': 0.0
  });

  MQTTRobotService() {
    // Initialize topics
    _topicManualControl = 'starerra/robot/$_robotId/control/manual';
    _topicExecuteCommand = 'starerra/robot/$_robotId/commands/execute';
    _topicTaskFeedback = 'starerra/robot/$_robotId/status/task_feedback';
    _topicConnectionStatus = 'starerra/robot/$_robotId/status/connection';

    // Automatically attempt to connect when the service is created
    connect();
  }

  // --- CONNECTION LOGIC ---

  Future<void> connect() async {
    if (_isConnecting ||
        connectionState.value == RobotConnectionState.connected) {
      debugPrint(
          "MQTT: Connection attempt ignored. Already connecting or connected.");
      return;
    }

    _isConnecting = true;
    connectionState.value = RobotConnectionState.connecting;
    lastTaskFeedback.value = "Connecting to $_brokerAddress...";
    notifyListeners();

    _client = MqttServerClient(_brokerAddress, _clientIdentifier);
    _client.port = _port;
    _client.logging(on: true);
    _client.keepAlivePeriod = 60;
    _client.onConnected = _onConnected;
    _client.onDisconnected = _onDisconnected;
    _client.connectTimeoutPeriod = 5000; // 5 seconds

    try {
      final connMessage = MqttConnectMessage()
          .withClientIdentifier(_clientIdentifier)
          .startClean();
      _client.connectionMessage = connMessage;

      debugPrint("MQTT: Attempting to connect to $_brokerAddress...");
      await _client.connect();

      if (_client.connectionStatus!.state != MqttConnectionState.connected) {
        _handleConnectionFailure(
            "Connection failed: ${_client.connectionStatus}");
      }
    } catch (e) {
      debugPrint("MQTT: EXCEPTION during connection: $e");
      _handleConnectionFailure("Connection failed. Check IP and network.");
    }
  }

  void _handleConnectionFailure(String message) {
    debugPrint("MQTT: $message");
    connectionState.value = RobotConnectionState.error;
    lastTaskFeedback.value = "Connection Failed. Check IP & WiFi.";
    _isConnecting = false;
    notifyListeners();
  }

  // --- ALL METHODS BELOW ARE 100% UNCHANGED FROM YOUR ORIGINAL CODE ---

  void _onConnected() {
    _isConnecting = false;
    connectionState.value = RobotConnectionState.connected;
    lastTaskFeedback.value = "Connected to robot";
    debugPrint('MQTT: Connected successfully!');

    _client.subscribe(_topicTaskFeedback, MqttQos.atLeastOnce);
    _client.subscribe('robot/status/pose', MqttQos.atLeastOnce);

    _client.updates!.listen((List<MqttReceivedMessage<MqttMessage>> messages) {
      for (var message in messages) {
        final MqttPublishMessage recMess =
            message.payload as MqttPublishMessage;
        final payload =
            MqttPublishPayload.bytesToStringAsString(recMess.payload.message);
        _handleMessage(message.topic, payload);
      }
    });

    _publishMessage(_topicConnectionStatus, {
      'client_id': _clientIdentifier,
      'status': 'connected',
      'timestamp': DateTime.now().millisecondsSinceEpoch
    });
    notifyListeners();
  }

  void _onDisconnected() {
    _isConnecting = false;
    connectionState.value = RobotConnectionState.disconnected;
    lastTaskFeedback.value = "Disconnected from robot";
    debugPrint('MQTT: Disconnected');
    notifyListeners();
  }

  void disconnect() {
    _client.disconnect();
  }

  void _handleMessage(String topic, String payload) {
    debugPrint('MQTT: Received on $topic: $payload');
    try {
      final data = json.decode(payload);
      if (topic == _topicTaskFeedback) {
        lastTaskFeedback.value =
            "Robot: ${data['message'] ?? data['status'] ?? 'Task updated'}";
      } else if (topic == 'robot/status/pose') {
        robotPose.value = {
          'x': data['x'] != null ? data['x'].toDouble() : 0.0,
          'y': data['y'] != null ? data['y'].toDouble() : 0.0,
          'theta': data['theta'] != null ? data['theta'].toDouble() : 0.0,
          'navigating': data['navigating'] ?? false,
          'demo_active': data['demo_active'] ?? false,
          'progress':
              data['progress'] != null ? data['progress'].toDouble() : 0.0,
        };
      }
      notifyListeners();
    } catch (e) {
      debugPrint('MQTT: Error parsing message: $e');
    }
  }

  void _publishMessage(String topic, Map<String, dynamic> message) {
    if (connectionState.value != RobotConnectionState.connected) {
      debugPrint("MQTT Error: Cannot publish, client disconnected.");
      return;
    }
    final builder = MqttClientPayloadBuilder();
    builder.addString(json.encode(message));
    _client.publishMessage(topic, MqttQos.atLeastOnce, builder.payload!);
  }

  void sendManualControl(String direction, [double speed = 1.0]) {
    _publishMessage(
        _topicManualControl, {'direction': direction, 'speed': speed});
  }

  void sendExecuteCommand(String action, {Map<String, dynamic>? params}) {
    _publishMessage(_topicExecuteCommand, {
      'task_id': 'task_${DateTime.now().millisecondsSinceEpoch}',
      'action': action,
      'params': params ?? {},
    });
  }

  void sendCommand(String command) {
    if (command.startsWith('motors:set_target:')) {
      final direction = command.split(':')[2];
      sendManualControl(direction);
    } else if (command.startsWith('motors:e_stop')) {
      sendExecuteCommand('emergency_stop');
    } else if (command.startsWith('motors:set_speed:')) {
      final level = int.parse(command.split(':')[2]);
      sendExecuteCommand('set_speed', params: {'level': level});
    } else if (command.startsWith('motors:rough_terrain:')) {
      sendExecuteCommand('toggle_rough_terrain');
    } else if (command.startsWith('gardener:')) {
      final action = command.split(':')[1];
      sendExecuteCommand(action);
    } else if (command.startsWith('navigation:')) {
      final parts = command.split(':');
      final action = parts[1];
      if (action == 'goto') {
        final coords = parts[2].split(',');
        sendExecuteCommand('navigate_to', params: {
          'x': double.parse(coords[0]),
          'y': double.parse(coords[1])
        });
      } else if (action == 'set_pose') {
        final coords = parts[2].split(',');
        sendExecuteCommand('set_pose', params: {
          'x': double.parse(coords[0]),
          'y': double.parse(coords[1]),
          'theta': double.parse(coords[2])
        });
      } else {
        sendExecuteCommand(action);
      }
    } else if (command.startsWith('demo:')) {
      final parts = command.split(':');
      final action = parts[1];
      if (action == 'start') {
        sendExecuteCommand('start_demo', params: {'demo': parts[2]});
      } else {
        sendExecuteCommand('stop_demo');
      }
    } else {
      sendExecuteCommand('custom', params: {'command': command});
    }
  }

  void moveForward() => sendManualControl('forward');
  void moveBackward() => sendManualControl('backward');
  void moveLeft() => sendManualControl('left');
  void moveRight() => sendManualControl('right');
  void stop() => sendManualControl('stop');
  void emergencyStop() => sendExecuteCommand('emergency_stop');
  void setSpeed(int level) =>
      sendExecuteCommand('set_speed', params: {'level': level});
  void toggleRoughTerrain() => sendExecuteCommand('toggle_rough_terrain');
  void toggleStorage() => sendExecuteCommand('toggle_storage');
  void startDrillCycle() => sendExecuteCommand('start_drill_cycle');
  void startWaterCycle() => sendExecuteCommand('start_water_cycle');
  void navigateTo(double x, double y) =>
      sendExecuteCommand('navigate_to', params: {'x': x, 'y': y});
  void setPose(double x, double y, double theta) =>
      sendExecuteCommand('set_pose', params: {'x': x, 'y': y, 'theta': theta});
  void stopNavigation() => sendExecuteCommand('stop_navigation');
  void getPose() => sendExecuteCommand('get_pose');
  void startDemo(String demo) =>
      sendExecuteCommand('start_demo', params: {'demo': demo});
  void stopDemo() => sendExecuteCommand('stop_demo');

  bool get isConnected =>
      connectionState.value == RobotConnectionState.connected;
}
