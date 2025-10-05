import 'package:http/http.dart' as http;
import 'package:flutter/foundation.dart';

// Enum to track the connection status for the UI
enum RobotConnectionState { disconnected, connected, error, connecting }

class HttpRobotService {
  // We use the robot's permanent network name by default.
  // This avoids the need for the user to ever type an IP address.
  final ValueNotifier<String> robotAddress = ValueNotifier("robot.local");

  // Notifiers to update the UI in real-time
  final ValueNotifier<RobotConnectionState> connectionState =
      ValueNotifier(RobotConnectionState.disconnected);
  final ValueNotifier<String> lastTaskFeedback =
      ValueNotifier("Ready to connect.");

  // This is a fallback function in case mDNS ('robot.local') doesn't work
  // on a specific network, allowing the user to enter the IP manually.
  void setRobotAddress(String address) {
    robotAddress.value = address;
    debugPrint(
        "HttpRobotService: Address manually set to ${robotAddress.value}");
  }

  // This is the main function your UI will call to send a command.
  Future<void> sendCommand(String command) async {
    // The final URL will look like: http://robot.local/control?cmd=...
    final url = Uri.http(robotAddress.value, '/control', {'cmd': command});

    debugPrint("Sending command: $url");
    lastTaskFeedback.value = "Sending: $command";
    connectionState.value = RobotConnectionState.connecting;

    try {
      // Send the command and set a 4-second timeout.
      final response = await http.get(url).timeout(const Duration(seconds: 4));

      if (response.statusCode == 200) {
        // Success!
        debugPrint("Command sent successfully.");
        lastTaskFeedback.value = "OK: $command";
        connectionState.value = RobotConnectionState.connected;
      } else {
        // The robot received the command but reported an error.
        debugPrint(
            "Error sending command. Status code: ${response.statusCode}");
        lastTaskFeedback.value =
            "Error: Robot responded with ${response.statusCode}";
        connectionState.value = RobotConnectionState.error;
      }
    } catch (e) {
      // An error occurred, likely a timeout or network issue.
      debugPrint("Exception caught while sending command: $e");
      lastTaskFeedback.value = "Error: Connection failed. Check Wi-Fi.";
      connectionState.value = RobotConnectionState.error;
    }
  }
}
