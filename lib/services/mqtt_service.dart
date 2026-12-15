// lib/services/mqtt_service.dart
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:mqtt_client/mqtt_client.dart';
import 'package:mqtt_client/mqtt_server_client.dart';
// Asegúrate que la ruta a tu modelo es correcta.
// Si no tienes el modelo, puedes comentar la línea y la que lo usa.
// import '../models/robot_status.dart';

// Enum para el estado de la conexión, útil para la UI
enum MqttConnectionState { connected, disconnected, connecting }

class MqttService with ChangeNotifier {
  late MqttServerClient _client;

  // =======================================================================
  // Configure the MQTT broker with --dart-define=STARTERRA_MQTT_HOST=your-broker-host.
  final String _serverIp = const String.fromEnvironment('STARTERRA_MQTT_HOST', defaultValue: 'localhost');
  // =======================================================================

  final int _port = 1883;
  final String _clientIdentifier =
      'flutter_app_client_${DateTime.now().millisecondsSinceEpoch}';
  final String _robotId = 'gardener001';

  // Tópicos (deben coincidir con los del script del robot)
  late final String _topicManualControl;
  late final String _topicExecuteCommand;
  late final String _topicTaskFeedback;

  // Notificadores de estado para la UI
  ValueNotifier<MqttConnectionState> connectionState = ValueNotifier(
    MqttConnectionState.disconnected,
  );
  ValueNotifier<String> lastTaskFeedback = ValueNotifier('');

  MqttService() {
    // Inicializar tópicos
    _topicManualControl = 'starerra/robot/$_robotId/control/manual';
    _topicExecuteCommand = 'starerra/robot/$_robotId/commands/execute';
    _topicTaskFeedback = 'starerra/robot/$_robotId/status/task_feedback';

    _client = MqttServerClient(_serverIp, _clientIdentifier);
    _client.port = _port;
    _client.logging(on: kDebugMode); // Muestra logs útiles en modo debug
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
      print('MQTT: Conectando al broker en $_serverIp...');
      await _client.connect();
    } catch (e) {
      print('MQTT Exception: $e');
      disconnect();
    }
  }

  void _onConnected() {
    connectionState.value = MqttConnectionState.connected;
    print('MQTT: ¡Conectado!');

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
    print('MQTT: Mensaje recibido en $topic: $payload');
    final data = json.decode(payload);

    if (topic == _topicTaskFeedback) {
      lastTaskFeedback.value =
          "Tarea ${data['task_id']}: ${data['status']} - ${data['message'] ?? ''}";
    }
    notifyListeners(); // Notifica a los widgets que escuchan
  }

  void _onDisconnected() {
    connectionState.value = MqttConnectionState.disconnected;
    print('MQTT: Desconectado');
  }

  void _onSubscribed(String topic) {
    print('MQTT: Suscrito al tópico: $topic');
  }

  void _publishMessage(String topic, Map<String, dynamic> message) {
    if (connectionState.value != MqttConnectionState.connected) {
      print("MQTT Error: No se puede publicar, cliente desconectado.");
      return;
    }
    final builder = MqttClientPayloadBuilder();
    builder.addString(json.encode(message));
    _client.publishMessage(topic, MqttQos.atLeastOnce, builder.payload!);
    print('MQTT: Publicado en $topic: ${json.encode(message)}');
  }

  // --- Funciones públicas para ser llamadas desde la UI ---

  void sendManualControl(String direction, double speed) {
    final message = {'direction': direction, 'speed': speed};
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

  void disconnect() {
    _client.disconnect();
    _onDisconnected();
  }
}
