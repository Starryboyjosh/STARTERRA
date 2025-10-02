// lib/services/mqtt_service.dart
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:mqtt_client/mqtt_client.dart';
import 'package:mqtt_client/mqtt_server_client.dart';

enum MqttConnectionState { connected, disconnected, connecting }

class MqttService with ChangeNotifier {
  late MqttServerClient _client;

  // =======================================================================
  // IMPORTANT! Make sure this IP address is correct for your network.
  final String _serverIp = '[REDACTED_PRIVATE_IP]';
  // =======================================================================

  final int _port = 1883;
  final String _clientIdentifier =
      'flutter_app_client_${DateTime.now().millisecondsSinceEpoch}';
  final String _robotId = 'gardener001';

  late final String _topicManualControl;
  late final String _topicExecuteCommand;
  late final String _topicTaskFeedback;
  late final String _topicTerrainMode;

  ValueNotifier<MqttConnectionState> connectionState = ValueNotifier(
    MqttConnectionState.disconnected,
  );
  ValueNotifier<String> lastTaskFeedback = ValueNotifier('');

  MqttService() {
    _topicManualControl = 'starerra/robot/$_robotId/control/manual';
    _topicExecuteCommand = 'starerra/robot/$_robotId/commands/execute';
    _topicTaskFeedback = 'starerra/robot/$_robotId/status/task_feedback';
    _topicTerrainMode = 'starerra/robot/$_robotId/control/terrain_mode';

    _client = MqttServerClient(_serverIp, _clientIdentifier);
    _client.port = _port;
    _client.logging(on: kDebugMode);
    _client.onConnected = _onConnected;
    _client.onDisconnected = _onDisconnected;
    _client.onSubscribed = _onSubscribed;
    _client.keepAlivePeriod = 60;
  }

  Future<void> connect() async {
    if (connectionState.value == MqttConnectionState.connected) return;
    connectionState.value = MqttConnectionState.connecting;

    final connMessage =
        MqttConnectMessage()
            .withClientIdentifier(_clientIdentifier)
            .startClean();
    _client.connectionMessage = connMessage;

    try {
      debugPrint('MQTT: Connecting to broker at $_serverIp...');
      await _client.connect();
    } catch (e) {
      debugPrint('MQTT Exception: $e');
      disconnect();
    }
  }

  void _onConnected() {
    connectionState.value = MqttConnectionState.connected;
    debugPrint('MQTT: Connected!');
    _client.subscribe(_topicTaskFeedback, MqttQos.atLeastOnce);
    _client.updates!.listen((List<MqttReceivedMessage<MqttMessage>> c) {
      final MqttPublishMessage recMess = c[0].payload as MqttPublishMessage;
      final payload = MqttPublishPayload.bytesToStringAsString(
        recMess.payload.message,
      );
      _handleMessage(c[0].topic, payload);
    });
  }

  void _handleMessage(String topic, String payload) {
    debugPrint('MQTT: Message received on $topic: $payload');
    final data = json.decode(payload);
    if (topic == _topicTaskFeedback) {
      lastTaskFeedback.value =
          "Task ${data['task_id']}: ${data['status']} - ${data['message'] ?? ''}";
    }
    notifyListeners();
  }

  void _onDisconnected() {
    connectionState.value = MqttConnectionState.disconnected;
    debugPrint('MQTT: Disconnected');
  }

  void _onSubscribed(String topic) {
    debugPrint('MQTT: Subscribed to topic: $topic');
  }

  void _publishMessage(String topic, Map<String, dynamic> message) {
    if (connectionState.value != MqttConnectionState.connected) {
      debugPrint("MQTT Error: Cannot publish, client disconnected.");
      return;
    }
    final builder = MqttClientPayloadBuilder();
    builder.addString(json.encode(message));
    _client.publishMessage(topic, MqttQos.atLeastOnce, builder.payload!);
    debugPrint('MQTT: Published to $topic: ${json.encode(message)}');
  }

  // --- Public Functions ---

  /// Sends combined linear and angular velocity.
  void sendVelocityCommand(double linear, double angular) {
    final message = {'linear': linear, 'angular': angular};
    _publishMessage(_topicManualControl, message);
  }

  void sendExecuteCommand(String action, {Map<String, dynamic>? params}) {
    final message = {
      'task_id': 'task_${DateTime.now().millisecondsSinceEpoch}',
      'action': action,
      'params': params ?? {},
    };
    _publishMessage(_topicExecuteCommand, message);
  }

  /// Sends a command to change the robot's terrain mode.
  void sendTerrainMode(String mode) {
    final message = {'mode': mode};
    _publishMessage(_topicTerrainMode, message);
  }

  void disconnect() {
    _client.disconnect();
    _onDisconnected();
  }
}
