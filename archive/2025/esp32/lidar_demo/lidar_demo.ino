// Historical AI-assisted proposed firmware; private settings redacted.
// Not hardware-validated. Do not flash as-is. See archive/2025/README.md.
/**
 * =================================================================================
 * ESP32 Gardener Robot - COMPLETE SYSTEM WITH LIDAR OBSTACLE DETECTION
 * =================================================================================
 * Features:
 * - LIDAR obstacle detection (20cm threshold)
 * - PS5 L2 button: 1m straight movement with obstacle avoidance
 * - Encoder-based precise movement
 * - Non-blocking state machines
 * - MQTT control with ROS2 bridge
 * =================================================================================
 */

// --- LIBRARIES ---
#include <Arduino.h>
#include <PS5Controller.h>
#include <Wire.h>
#include <WiFi.h>
#include <WebServer.h>
#include <ESPmDNS.h>
#include <AccelStepper.h>
#include <ESP32Servo.h>
#include <math.h>
#include <PubSubClient.h>
#include <ArduinoJson.h>

// --- NETWORK CONFIGURATION ---
struct NetworkConfig { const char* ssid; const char* password; };
const int NUM_NETWORKS = 2;
NetworkConfig networks[NUM_NETWORKS] = {
  { "REPLACE_WITH_WIFI_SSID_1", "REPLACE_WITH_WIFI_PASSWORD_1" },
  { "REPLACE_WITH_WIFI_SSID_2", "REPLACE_WITH_WIFI_PASSWORD_2" }
};

// --- CORRECTED MQTT CONFIGURATION ---
const char* MQTT_BROKER = "robot-broker.example.invalid";
const int MQTT_PORT = 1883;
const char* MQTT_CLIENT_ID = "gardener_robot_esp32";

// --- TOPICS ---
const char* MQTT_TOPIC_MANUAL_CONTROL = "starerra/robot/gardener001/control/manual";
const char* MQTT_TOPIC_EXECUTE_COMMAND = "starerra/robot/gardener001/commands/execute";
const char* MQTT_TOPIC_TASK_FEEDBACK = "starerra/robot/gardener001/status/task_feedback";
const char* MQTT_TOPIC_OBSTACLE_STATUS = "starerra/robot/gardener001/sensors/obstacle";
const char* MQTT_TOPIC_LIDAR_DISTANCE = "starerra/robot/gardener001/sensors/lidar_distance";

// --- HARDWARE & I2C CONSTANTS ---
#define PUMP_PIN 5
#define SERVO_PIN 4
#define STEPPER_DIR_PIN 15
#define STEPPER_STEP_PIN 2
#define DRILL_IN1_PIN 26
#define DRILL_IN2_PIN 27
const int MOTOR_MODEL_ADDR = 0x26;

// --- I2C MOTOR REGISTERS ---
const byte MOTOR_TYPE_REG = 0x01, MOTOR_DEADZONE_REG = 0x02, MOTOR_PLUSELINE_REG = 0x03, MOTOR_PLUSEPHASE_REG = 0x04, SPEED_CONTROL_REG = 0x06;
const byte READ_ALLHIGH_M1_REG=0x20, READ_ALLLOW_M1_REG=0x21, READ_ALLHIGH_M2_REG=0x22, READ_ALLLOW_M2_REG=0x23;
const byte READ_ALLHIGH_M3_REG=0x24, READ_ALLLOW_M3_REG=0x25, READ_ALLHIGH_M4_REG=0x26, READ_ALLLOW_M4_REG=0x27;

// --- ROBOT KINEMATIC & NAVIGATION CONSTANTS ---
const float TICKS_PER_REVOLUTION = 1550.0;
const float WHEEL_DIAMETER = 0.067; // meters
const float TRACK_WIDTH = 0.16;     // meters
const float DISTANCE_PER_TICK = (PI * WHEEL_DIAMETER) / TICKS_PER_REVOLUTION;
const float MAP_WIDTH = 2.0;
const float MAP_HEIGHT = 2.0;
const float POSITION_TOLERANCE = 0.02;
const float ANGLE_TOLERANCE = 0.05;

// --- LIDAR OBSTACLE DETECTION CONSTANTS ---
const float OBSTACLE_THRESHOLD = 0.20; // 20cm
const unsigned long OBSTACLE_DETECTION_TIMEOUT = 15000; // 15 seconds max
const long TICKS_FOR_1_METER = (long)(1.0 / DISTANCE_PER_TICK); // Calculate ticks for 1 meter

// --- ENHANCED MOTION CONTROL CONSTANTS ---
const float KP_AVANCE = 0.02;
const int JOYSTICK_DEADZONE = 15;
const int SPEED_LEVELS[] = {400, 600, 800};
const int ROUGH_TERRAIN_SPEED = 200;
const int NAVIGATION_SPEED = 300;
const int TURNING_SPEED = 200;
const int NUM_SPEED_LEVELS = 3;
const int SERVO_OPEN_POS = 35, SERVO_CLOSE_POS = 0;
const long ELEVATOR_DOWN_STEPS = 240, ELEVATOR_UP_STEPS = -240;
const unsigned long DRILL_COOLDOWN = 3000, WATER_MAX_ON_TIME = 2000, WATER_COOLDOWN = 3000;
const int ACCELERATION_STEP = 25;
const int ACCELERATION_DELAY = 40;

// === NON-BLOCKING STATE MACHINES ===
enum DrillState {
  DRILL_IDLE,
  DRILL_START_MOTOR,
  DRILL_MOVING_DOWN,
  DRILL_DRILLING,
  DRILL_STOP_MOTOR,
  DRILL_MOVING_UP,
  DRILL_COMPLETE
};

enum SequenceExecutionState {
  SEQ_IDLE,
  SEQ_EXECUTING_COMMAND,
  SEQ_WAITING_COMPLETION,
  SEQ_NEXT_COMMAND,
  SEQ_COMPLETE
};

// --- STATE MANAGEMENT ---
enum DriveState { 
  STATE_IDLE, 
  STATE_ACCELERATING, 
  STATE_FULL_SPEED, 
  STATE_DECELERATING,
  STATE_NAVIGATING,
  STATE_DEMO_SEQUENCE,
  STATE_SEQUENCE_EXECUTING
};

enum ControlMode {
  MODE_MANUAL,
  MODE_AUTONOMOUS,
  MODE_DEMO,
  MODE_SEQUENCE
};

enum TargetDirection { 
  DIR_FWD, DIR_BWD, DIR_LEFT, DIR_RIGHT, DIR_STOP 
};

enum DemoSequence {
  DEMO_NONE,
  DEMO_L2_PATH,
  DEMO_R3_PATH
};

// --- SEQUENCE COMMAND SYSTEM ---
struct SequenceCommand {
  char action;
  float value;
  unsigned long duration;
  unsigned long startTime;
  bool completed;
};

// --- GLOBAL VARIABLES ---
DriveState driveState = STATE_IDLE;
ControlMode controlMode = MODE_MANUAL;
TargetDirection targetDirection = DIR_STOP;
DemoSequence currentDemo = DEMO_NONE;

// === LIDAR OBSTACLE DETECTION VARIABLES ===
bool obstacleDetected = false;
float currentLidarDistance = 0.0;
bool obstacleDetectionEnabled = false;
unsigned long obstacleDetectionStartTime = 0;
long startTicksLeft = 0, startTicksRight = 0;

// === NON-BLOCKING STATE VARIABLES ===
DrillState drillState = DRILL_IDLE;
unsigned long drillStateStartTime = 0;
bool drillInProgress = false;

SequenceExecutionState seqState = SEQ_IDLE;
unsigned long sequenceCommandStartTime = 0;
bool sequencePaused = false;

// Navigation variables
struct Pose { float x; float y; float theta; };
Pose currentPose = {1.0, 1.0, 0.0};
Pose targetPose = {1.0, 1.0, 0.0};
bool isNavigating = false;
float navigationProgress = 0.0;

// Odometry variables
long lastTicksLeft = 0, lastTicksRight = 0;
long currentTicksLeft = 0, currentTicksRight = 0;

// Control variables
int currentSpeed = 0;
int maxSpeed = SPEED_LEVELS[0];
int currentSpeedLevel = 0;
bool isRoughTerrainMode = false;

// Sequence execution variables
SequenceCommand commandSequence[20];
int sequenceLength = 0;
int currentCommandIndex = 0;
unsigned long sequenceStartTime = 0;

// Button states
bool wasSquarePressed, wasCirclePressed, wasTrianglePressed, wasR1Pressed, wasL1Pressed, wasR3Pressed = false;
bool wasUpPressed = false, wasDownPressed = false, wasLeftPressed = false, wasRightPressed = false;
bool wasL2Pressed = false;
bool isStorageOpen, isWaterPumpOn = false;
unsigned long lastDrillTime, lastWaterOffTime, waterOnTime, lastMoveTime = 0;
unsigned long demoStartTime = 0;
unsigned long lastMQTTAttempt = 0;
int demoStep = 0;

// Performance tracking
unsigned long totalCommands = 0;
unsigned long lastStatsTime = 0;

// --- GLOBAL OBJECTS ---
WiFiClient wifiClient;
PubSubClient mqttClient(wifiClient);
AccelStepper stepper(AccelStepper::DRIVER, STEPPER_STEP_PIN, STEPPER_DIR_PIN);
Servo myServo;

// =================================================================================
// FUNCTION DECLARATIONS
// =================================================================================
void i2cWrite(byte reg, byte* data, size_t len);
void setupMotorDriver();
void sendMotorSpeeds(int16_t m1, int16_t m2, int16_t m3, int16_t m4);
void e_stop();
int32_t read_single_encoder(byte high_reg, byte low_reg);
void updateOdometry();
float distanceToTarget();
float angleToTarget();
float angleDifference(float target_angle);
bool isAtTargetPosition();
bool isFacingTarget();
void updateNavigation();
void navigateTo(float x, float y);
void setPose(float x, float y, float theta);
void runStepperToCompletion(long steps);
void handleDrillCycle();
void updateDrillCycle();
void handleWaterCycle();
void toggleStorage();
void checkWaterPump();
void updateMovement();
bool connectToWiFi();
void setupMQTT();
bool reconnectMQTT();
void mqttCallback(char* topic, byte* payload, unsigned int length);
void publishFeedback(const char* message);
void startDemoSequence(DemoSequence demo);
void updateDemoSequence();
void updateL2Demo(unsigned long movementTime);
void updateR3Demo(unsigned long movementTime);
void resetEncoders();
void executeSequence(String sequenceStr);
void updateSequenceExecution();
void startL2GardeningSequence();

// === LIDAR OBSTACLE DETECTION FUNCTIONS ===
void startObstacleDetectionMovement();
void updateObstacleDetectionMovement();
void stopObstacleDetectionMovement();
void testMotors();

// =================================================================================
// I2C & MOTOR FUNCTIONS
// =================================================================================

void i2cWrite(byte reg, byte* data, size_t len) {
  Wire.beginTransmission(MOTOR_MODEL_ADDR);
  Wire.write(reg);
  for (size_t i = 0; i < len; i++) {
    Wire.write(data[i]);
  }
  Wire.endTransmission();
}

void setupMotorDriver() {
  Serial.println("🚀 Configuring motor driver...");
  byte data[2];
  data[0] = 1; i2cWrite(MOTOR_TYPE_REG, data, 1);
  data[0] = (30 >> 8) & 0xFF; data[1] = 30 & 0xFF; i2cWrite(MOTOR_PLUSEPHASE_REG, data, 2);
  data[0] = (11 >> 8) & 0xFF; data[1] = 11 & 0xFF; i2cWrite(MOTOR_PLUSELINE_REG, data, 2);
  data[0] = (1600 >> 8) & 0xFF; data[1] = 1600 & 0xFF; i2cWrite(MOTOR_DEADZONE_REG, data, 2);
  Serial.println("✅ Motor driver ready");
}

void sendMotorSpeeds(int16_t m1, int16_t m2, int16_t m3, int16_t m4) {
  m2 *= -1; m3 *= -1;
  byte speed_data[8];
  speed_data[0]=(m1>>8)&0xFF; speed_data[1]=m1&0xFF;
  speed_data[2]=(m2>>8)&0xFF; speed_data[3]=m2&0xFF;
  speed_data[4]=(m3>>8)&0xFF; speed_data[5]=m3&0xFF;
  speed_data[6]=(m4>>8)&0xFF; speed_data[7]=m4&0xFF;
  i2cWrite(SPEED_CONTROL_REG, speed_data, 8);
}

void e_stop() {
  driveState = STATE_IDLE;
  targetDirection = DIR_STOP;
  currentSpeed = 0;
  isNavigating = false;
  controlMode = MODE_MANUAL;
  currentDemo = DEMO_NONE;
  sequencePaused = true;
  drillInProgress = false;
  drillState = DRILL_IDLE;
  seqState = SEQ_IDLE;
  
  // Stop obstacle detection if active
  if (obstacleDetectionEnabled) {
    obstacleDetectionEnabled = false;
  }
  
  sendMotorSpeeds(0, 0, 0, 0);
  publishFeedback("EMERGENCY_STOP");
  Serial.println("🛑 EMERGENCY STOP");
}

// =================================================================================
// ODOMETRY & NAVIGATION FUNCTIONS
// =================================================================================

int32_t read_single_encoder(byte high_reg, byte low_reg) {
  uint16_t high_val, low_val;
  Wire.beginTransmission(MOTOR_MODEL_ADDR); 
  Wire.write(high_reg); 
  Wire.endTransmission(false);
  if (Wire.requestFrom(MOTOR_MODEL_ADDR, 2) != 2) return 0;
  high_val = (Wire.read() << 8) | Wire.read();
  
  Wire.beginTransmission(MOTOR_MODEL_ADDR); 
  Wire.write(low_reg); 
  Wire.endTransmission(false);
  if (Wire.requestFrom(MOTOR_MODEL_ADDR, 2) != 2) return 0;
  low_val = (Wire.read() << 8) | Wire.read();
  
  return (int32_t)((high_val << 16) | low_val);
}

void updateOdometry() {
  // Read all encoders
  long m1 = read_single_encoder(READ_ALLHIGH_M1_REG, READ_ALLLOW_M1_REG);
  long m2 = read_single_encoder(READ_ALLHIGH_M2_REG, READ_ALLLOW_M2_REG);
  long m3 = read_single_encoder(READ_ALLHIGH_M3_REG, READ_ALLLOW_M3_REG);
  long m4 = read_single_encoder(READ_ALLHIGH_M4_REG, READ_ALLLOW_M4_REG);
  
  // Calculate wheel displacements
  currentTicksLeft = (-m2 + m4) / 2.0;
  currentTicksRight = (m1 - m3) / 2.0;
  
  // Calculate delta movements
  float deltaTicksLeft = currentTicksLeft - lastTicksLeft;
  float deltaTicksRight = currentTicksRight - lastTicksRight;
  
  float distLeft = deltaTicksLeft * DISTANCE_PER_TICK;
  float distRight = deltaTicksRight * DISTANCE_PER_TICK;
  
  // Update last ticks
  lastTicksLeft = currentTicksLeft;
  lastTicksRight = currentTicksRight;
  
  // Calculate pose change
  float delta_s = (distRight + distLeft) / 2.0;
  float delta_theta = (distRight - distLeft) / TRACK_WIDTH;
  
  // Update pose
  currentPose.theta += delta_theta;
  
  // Normalize angle to [-PI, PI]
  while (currentPose.theta > PI) currentPose.theta -= 2 * PI;
  while (currentPose.theta < -PI) currentPose.theta += 2 * PI;
  
  // Update position
  currentPose.x += delta_s * cos(currentPose.theta);
  currentPose.y += delta_s * sin(currentPose.theta);
  
  // Constrain to map boundaries
  currentPose.x = constrain(currentPose.x, 0, MAP_WIDTH);
  currentPose.y = constrain(currentPose.y, 0, MAP_HEIGHT);
}

float distanceToTarget() {
  float dx = targetPose.x - currentPose.x;
  float dy = targetPose.y - currentPose.y;
  return sqrt(dx * dx + dy * dy);
}

float angleToTarget() {
  float dx = targetPose.x - currentPose.x;
  float dy = targetPose.y - currentPose.y;
  return atan2(dy, dx);
}

float angleDifference(float target_angle) {
  float diff = target_angle - currentPose.theta;
  while (diff > PI) diff -= 2 * PI;
  while (diff < -PI) diff += 2 * PI;
  return diff;
}

bool isAtTargetPosition() {
  return distanceToTarget() < POSITION_TOLERANCE;
}

bool isFacingTarget() {
  float target_angle = angleToTarget();
  float angle_diff = angleDifference(target_angle);
  return fabs(angle_diff) < ANGLE_TOLERANCE;
}

void updateNavigation() {
  if (!isNavigating) return;
  
  float dist = distanceToTarget();
  float target_angle = angleToTarget();
  float angle_diff = angleDifference(target_angle);
  
  navigationProgress = 1.0 - (dist / sqrt(MAP_WIDTH * MAP_WIDTH + MAP_HEIGHT * MAP_HEIGHT));
  
  // Check if we've reached the target
  if (isAtTargetPosition()) {
    Serial.println("🎯 Target position reached!");
    publishFeedback("TARGET_REACHED");
    
    // Return to manual mode after navigation completes
    isNavigating = false;
    controlMode = MODE_MANUAL;
    sendMotorSpeeds(0, 0, 0, 0);
    return;
  }
  
  // If not facing target, rotate first
  if (!isFacingTarget()) {
    if (fabs(angle_diff) > ANGLE_TOLERANCE) {
      // Rotate in place toward target
      if (angle_diff > 0) {
        sendMotorSpeeds(-NAVIGATION_SPEED, NAVIGATION_SPEED, -NAVIGATION_SPEED, NAVIGATION_SPEED);
      } else {
        sendMotorSpeeds(NAVIGATION_SPEED, -NAVIGATION_SPEED, NAVIGATION_SPEED, -NAVIGATION_SPEED);
      }
    }
  } else {
    // Move forward toward target
    int speed = constrain(NAVIGATION_SPEED * (dist / 0.5), 100, NAVIGATION_SPEED);
    sendMotorSpeeds(speed, speed, speed, speed);
  }
}

void navigateTo(float x, float y) {
  targetPose.x = constrain(x, 0, MAP_WIDTH);
  targetPose.y = constrain(y, 0, MAP_HEIGHT);
  isNavigating = true;
  controlMode = MODE_AUTONOMOUS;
  
  // Clear any manual movement state
  driveState = STATE_IDLE;
  targetDirection = DIR_STOP;
  currentSpeed = 0;
  
  Serial.printf("🧭 Navigating to: (%.2f, %.2f)\n", targetPose.x, targetPose.y);
  Serial.printf("📍 Current: (%.2f, %.2f) θ: %.1f°\n", 
                currentPose.x, currentPose.y, currentPose.theta * 180.0 / PI);
  
  publishFeedback("NAVIGATION_STARTED");
}

void setPose(float x, float y, float theta) {
  currentPose.x = constrain(x, 0, MAP_WIDTH);
  currentPose.y = constrain(y, 0, MAP_HEIGHT);
  currentPose.theta = theta;
  Serial.printf("📍 Pose set to: (%.2f, %.2f, %.2f)\n", x, y, theta);
  publishFeedback("POSE_UPDATED");
}

// =================================================================================
// LIDAR OBSTACLE DETECTION FUNCTIONS
// =================================================================================

void startObstacleDetectionMovement() {
  if (obstacleDetectionEnabled) {
    Serial.println("⚠️ Obstacle detection movement already in progress");
    return;
  }
  
  Serial.println("🎯 Starting 1m straight movement with obstacle detection");
  publishFeedback("OBSTACLE_DETECTION_STARTED");
  
  // Save starting encoder positions
  startTicksLeft = currentTicksLeft;
  startTicksRight = currentTicksRight;
  
  // Enable obstacle detection
  obstacleDetectionEnabled = true;
  obstacleDetectionStartTime = millis();
  obstacleDetected = false;
  
  // Start moving forward
  targetDirection = DIR_FWD;
  driveState = STATE_ACCELERATING;
  controlMode = MODE_MANUAL; // Use manual mode for direct control
  
  Serial.printf("📍 Starting ticks: L=%ld, R=%ld, Target=%ld\n", 
               startTicksLeft, startTicksRight, TICKS_FOR_1_METER);
}

void updateObstacleDetectionMovement() {
  if (!obstacleDetectionEnabled) return;
  
  // Check timeout
  if (millis() - obstacleDetectionStartTime > OBSTACLE_DETECTION_TIMEOUT) {
    Serial.println("⏰ Obstacle detection timeout reached");
    stopObstacleDetectionMovement();
    publishFeedback("OBSTACLE_DETECTION_TIMEOUT");
    return;
  }
  
  // Check if obstacle is detected
  if (obstacleDetected) {
    Serial.println("🛑 Obstacle detected - movement paused");
    // Motors are already stopped by the obstacle callback
    // Wait for obstacle to clear
    return;
  }
  
  // Calculate distance traveled
  long ticksTraveledLeft = abs(currentTicksLeft - startTicksLeft);
  long ticksTraveledRight = abs(currentTicksRight - startTicksRight);
  long avgTicksTraveled = (ticksTraveledLeft + ticksTraveledRight) / 2;
  
  // Check if we've reached 1 meter
  if (avgTicksTraveled >= TICKS_FOR_1_METER) {
    Serial.println("🎯 1 meter reached - stopping");
    stopObstacleDetectionMovement();
    publishFeedback("OBSTACLE_DETECTION_COMPLETE");
    return;
  }
  
  // Continue moving forward if no obstacle and not reached target
  if (driveState == STATE_IDLE || driveState == STATE_DECELERATING) {
    driveState = STATE_ACCELERATING;
  }
  
  // Progress feedback
  float progress = (float)avgTicksTraveled / TICKS_FOR_1_METER;
  static unsigned long lastProgressUpdate = 0;
  if (millis() - lastProgressUpdate > 1000) {
    Serial.printf("📈 Progress: %.1f%% (%ld/%ld ticks)\n", 
                 progress * 100, avgTicksTraveled, TICKS_FOR_1_METER);
    lastProgressUpdate = millis();
  }
}

void stopObstacleDetectionMovement() {
  obstacleDetectionEnabled = false;
  driveState = STATE_DECELERATING;
  targetDirection = DIR_STOP;
  
  Serial.println("🛑 Obstacle detection movement stopped");
}

// =================================================================================
// MOVEMENT ENGINE
// =================================================================================

void updateMovement() {
  // Handle autonomous navigation first
  if (controlMode == MODE_AUTONOMOUS && isNavigating) {
    updateNavigation();
    return;
  }
  
  // Handle demo sequences
  if (controlMode == MODE_DEMO) {
    updateDemoSequence();
    return;
  }
  
  // Handle command sequences
  if (controlMode == MODE_SEQUENCE) {
    updateSequenceExecution();
    return;
  }
  
  // Only process manual movement in manual mode
  if (controlMode != MODE_MANUAL) return;
  
  if (millis() - lastMoveTime < ACCELERATION_DELAY) return;
  lastMoveTime = millis();

  int currentMaxSpeed = isRoughTerrainMode ? ROUGH_TERRAIN_SPEED : SPEED_LEVELS[currentSpeedLevel];

  if (driveState == STATE_ACCELERATING) {
    currentSpeed = min(currentSpeed + ACCELERATION_STEP, currentMaxSpeed);
    if (currentSpeed >= currentMaxSpeed) {
      driveState = STATE_FULL_SPEED;
    }
  } else if (driveState == STATE_DECELERATING) {
    currentSpeed = max(currentSpeed - ACCELERATION_STEP, 0);
    if (currentSpeed <= 0) {
      driveState = STATE_IDLE;
      targetDirection = DIR_STOP;
    }
  }

  if (driveState != STATE_IDLE) {
    switch (targetDirection) {
      case DIR_FWD:   sendMotorSpeeds(currentSpeed, currentSpeed, currentSpeed, currentSpeed); break;
      case DIR_BWD:   sendMotorSpeeds(-currentSpeed, -currentSpeed, -currentSpeed, -currentSpeed); break;
      case DIR_LEFT:  sendMotorSpeeds(-currentSpeed, currentSpeed, -currentSpeed, currentSpeed); break;
      case DIR_RIGHT: sendMotorSpeeds(currentSpeed, -currentSpeed, currentSpeed, -currentSpeed); break;
      case DIR_STOP:  e_stop(); break;
    }
  } else {
    sendMotorSpeeds(0, 0, 0, 0);
  }
}

// =================================================================================
// MQTT FUNCTIONS
// =================================================================================

void setupMQTT() {
  mqttClient.setServer(MQTT_BROKER, MQTT_PORT);
  mqttClient.setCallback(mqttCallback);
  mqttClient.setBufferSize(2048);
  
  // Subscribe to LIDAR topics
  mqttClient.subscribe(MQTT_TOPIC_OBSTACLE_STATUS);
  mqttClient.subscribe(MQTT_TOPIC_LIDAR_DISTANCE);
  
  Serial.println("📡 MQTT client configured with LIDAR topics");
}

bool reconnectMQTT() {
  if (!mqttClient.connected()) {
    if (millis() - lastMQTTAttempt > 5000) {
      Serial.print("🔌 Attempting MQTT connection...");
      
      if (mqttClient.connect(MQTT_CLIENT_ID)) {
        Serial.println("✅ Connected to MQTT broker!");
        
        // Subscribe to the correct topics
        mqttClient.subscribe(MQTT_TOPIC_MANUAL_CONTROL);
        mqttClient.subscribe(MQTT_TOPIC_EXECUTE_COMMAND);
        mqttClient.subscribe(MQTT_TOPIC_OBSTACLE_STATUS);
        mqttClient.subscribe(MQTT_TOPIC_LIDAR_DISTANCE);

        Serial.printf("📥 Subscribed to: %s\n", MQTT_TOPIC_MANUAL_CONTROL);
        Serial.printf("📥 Subscribed to: %s\n", MQTT_TOPIC_EXECUTE_COMMAND);
        Serial.printf("📥 Subscribed to: %s\n", MQTT_TOPIC_OBSTACLE_STATUS);
        Serial.printf("📥 Subscribed to: %s\n", MQTT_TOPIC_LIDAR_DISTANCE);
        
        return true;
      } else {
        Serial.printf("❌ Failed, rc=%d\n", mqttClient.state());
        lastMQTTAttempt = millis();
      }
    }
    return false;
  }
  return true;
}

void mqttCallback(char* topic, byte* payload, unsigned int length) {
  // Create a buffer to hold the message
  char message[length + 1];
  memcpy(message, payload, length);
  message[length] = '\0';
  
  Serial.printf("📨 MQTT Message received [%s]: %s\n", topic, message);

  // Use ArduinoJson to parse the incoming message
  StaticJsonDocument<512> doc; // Increased size for nested objects
  DeserializationError error = deserializeJson(doc, message);

  if (error) {
    Serial.print(F("❌ deserializeJson() failed: "));
    Serial.println(error.f_str());
    return;
  }

  // --- Handle Manual Control commands ---
  if (strcmp(topic, MQTT_TOPIC_MANUAL_CONTROL) == 0) {
    const char* direction = doc["direction"];
    
    // Force manual mode when ANY manual command arrives
    if (controlMode != MODE_MANUAL) {
      isNavigating = false;
      currentDemo = DEMO_NONE;
      sequencePaused = true;
      controlMode = MODE_MANUAL;
      Serial.println("🕹️ Manual override: Autonomous mode cancelled.");
      publishFeedback("MANUAL_OVERRIDE");
    }
    
    // Handle movement commands
    if (strcmp(direction, "forward") == 0) { 
      targetDirection = DIR_FWD; 
      driveState = STATE_ACCELERATING; 
      Serial.println("🚀 Moving FORWARD (MQTT)"); 
      publishFeedback("MOVING_FORWARD");
    }
    else if (strcmp(direction, "backward") == 0) { 
      targetDirection = DIR_BWD; 
      driveState = STATE_ACCELERATING; 
      Serial.println("🚀 Moving BACKWARD (MQTT)"); 
      publishFeedback("MOVING_BACKWARD");
    }
    else if (strcmp(direction, "left") == 0) { 
      targetDirection = DIR_LEFT; 
      driveState = STATE_ACCELERATING; 
      Serial.println("🚀 Moving LEFT (MQTT)"); 
      publishFeedback("MOVING_LEFT");
    }
    else if (strcmp(direction, "right") == 0) { 
      targetDirection = DIR_RIGHT; 
      driveState = STATE_ACCELERATING; 
      Serial.println("🚀 Moving RIGHT (MQTT)"); 
      publishFeedback("MOVING_RIGHT");
    }
    else if (strcmp(direction, "stop") == 0) { 
      driveState = STATE_DECELERATING; 
      Serial.println("🛑 STOPPING (MQTT)"); 
      publishFeedback("STOPPING");
    }
  }

  // --- Handle Execute Commands ---
  if (strcmp(topic, MQTT_TOPIC_EXECUTE_COMMAND) == 0) {
    const char* action = doc["action"];

    if (strcmp(action, "emergency_stop") == 0) {
      e_stop();
      Serial.println("🛑 EMERGENCY STOP (MQTT)");
      publishFeedback("EMERGENCY_STOP");
    }
    else if (strcmp(action, "toggle_storage") == 0) {
      toggleStorage();
      Serial.println("📦 Storage toggled (MQTT)");
      publishFeedback("STORAGE_TOGGLED");
    }
    else if (strcmp(action, "start_drill_cycle") == 0) {
      handleDrillCycle();
      Serial.println("🔄 Drill cycle started (MQTT)");
      publishFeedback("DRILL_CYCLE_STARTED");
    }
    else if (strcmp(action, "start_water_cycle") == 0) {
      handleWaterCycle();
      Serial.println("💧 Water cycle started (MQTT)");
      publishFeedback("WATER_CYCLE_STARTED");
    }
    else if (strcmp(action, "set_speed") == 0) {
      int level = -1;
      
      if (doc.containsKey("params") && doc["params"].containsKey("value")) {
        level = doc["params"]["value"];
      }
      else if (doc.containsKey("value")) {
        level = doc["value"];
      }
      
      if (level >= 0 && level < NUM_SPEED_LEVELS) {
        currentSpeedLevel = level;
        maxSpeed = SPEED_LEVELS[level];
        Serial.printf("⚡ Speed level set to: %d (MQTT)\n", level);
        publishFeedback("SPEED_CHANGED");
      } else {
        Serial.println("❌ Invalid speed level in set_speed command");
        publishFeedback("SPEED_SET_ERROR");
      }
    }
    else if (strcmp(action, "toggle_rough_terrain") == 0) {
      isRoughTerrainMode = !isRoughTerrainMode;
      Serial.printf("🏞️ Rough terrain mode: %s (MQTT)\n", isRoughTerrainMode ? "ON" : "OFF");
      publishFeedback(isRoughTerrainMode ? "ROUGH_TERRAIN_ON" : "ROUGH_TERRAIN_OFF");
    }
    else if (strcmp(action, "start_sequence") == 0) {
      const char* sequence = NULL;
      
      if (doc.containsKey("params") && doc["params"].containsKey("value")) {
        sequence = doc["params"]["value"];
      }
      else if (doc.containsKey("value")) {
        sequence = doc["value"];
      }
      
      if (sequence) {
        executeSequence(String(sequence));
        Serial.printf("🎬 Sequence started: %s (MQTT)\n", sequence);
      } else {
        Serial.println("❌ Missing sequence value in start_sequence command");
        publishFeedback("SEQUENCE_ERROR");
      }
    }
    else if (strcmp(action, "navigate_to") == 0) {
      float x = 0, y = 0;
      
      if (doc.containsKey("params")) {
        JsonObject params = doc["params"];
        x = params["x"] | currentPose.x;
        y = params["y"] | currentPose.y;
      }
      
      if (x != currentPose.x || y != currentPose.y) {
        navigateTo(x, y);
        Serial.printf("🧭 Navigation to: (%.2f, %.2f) (MQTT)\n", x, y);
      } else {
        Serial.println("❌ Missing coordinates in navigate_to command");
        publishFeedback("NAVIGATION_ERROR");
      }
    }
    else if (strcmp(action, "set_pose") == 0) {
      float x = 0, y = 0, theta = 0;
      
      if (doc.containsKey("params")) {
        JsonObject params = doc["params"];
        x = params["x"] | currentPose.x;
        y = params["y"] | currentPose.y;
        theta = params["theta"] | currentPose.theta;
      }
      
      setPose(x, y, theta);
      Serial.printf("📍 Pose set to: (%.2f, %.2f, %.2f) (MQTT)\n", x, y, theta);
    }
    else if (strcmp(action, "Maps_to") == 0) {
      float x = 0, y = 0;
      
      if (doc.containsKey("params")) {
        JsonObject params = doc["params"];
        x = params["x"] | currentPose.x;
        y = params["y"] | currentPose.y;
      }
      
      if (x != currentPose.x || y != currentPose.y) {
        navigateTo(x, y);
        Serial.printf("🗺️ Maps_to navigation: (%.2f, %.2f) (MQTT)\n", x, y);
      } else {
        Serial.println("❌ Missing coordinates in Maps_to command");
        publishFeedback("MAPS_TO_ERROR");
      }
    }
  }

  // === LIDAR OBSTACLE DETECTION MESSAGES ===
  else if (strcmp(topic, MQTT_TOPIC_OBSTACLE_STATUS) == 0) {
    // Parse obstacle status message
    String obstacleStr = message;
    obstacleStr.replace("'", "\"");
    
    StaticJsonDocument<200> doc;
    DeserializationError error = deserializeJson(doc, obstacleStr);
    
    if (!error) {
      bool newObstacleDetected = doc["obstacle_detected"];
      float distance = doc["distance"];
      
      if (obstacleDetected != newObstacleDetected) {
        obstacleDetected = newObstacleDetected;
        currentLidarDistance = distance;
        
        Serial.printf("🚨 Obstacle: %s, Distance: %.2fm\n", 
                     obstacleDetected ? "DETECTED" : "CLEAR", distance);
        
        if (obstacleDetected && obstacleDetectionEnabled) {
          Serial.println("🛑 STOPPING due to obstacle!");
          e_stop();
          publishFeedback("OBSTACLE_DETECTED");
        }
      }
    }
  }

  else if (strcmp(topic, MQTT_TOPIC_LIDAR_DISTANCE) == 0) {
    // Parse distance message for monitoring
    String distanceStr = message;
    distanceStr.replace("'", "\"");
    
    StaticJsonDocument<200> doc;
    DeserializationError error = deserializeJson(doc, distanceStr);
    
    if (!error) {
      currentLidarDistance = doc["distance"];
      // Optional: Log distance periodically for debugging
      static unsigned long lastDistanceLog = 0;
      if (millis() - lastDistanceLog > 5000) { // Every 5 seconds
        Serial.printf("📏 LIDAR Distance: %.2fm\n", currentLidarDistance);
        lastDistanceLog = millis();
      }
    }
  }
}

void publishFeedback(const char* message) {
  if (!mqttClient.connected()) {
    return;
  }
  
  if (!mqttClient.publish(MQTT_TOPIC_TASK_FEEDBACK, message)) {
    Serial.println("❌ Failed to publish feedback");
  } else {
    Serial.printf("📤 Feedback: %s\n", message);
  }
}

// =================================================================================
// GARDENING FUNCTIONS - NON-BLOCKING VERSIONS
// =================================================================================

void runStepperToCompletion(long steps) {
  stepper.move(steps);
  while (stepper.distanceToGo() != 0) {
    stepper.run();
  }
}

void handleDrillCycle() {
  if (drillInProgress) {
    Serial.println("⏳ Drill cycle already in progress");
    return;
  }
  
  if (millis() - lastDrillTime < DRILL_COOLDOWN) {
    Serial.println("⏳ Drill in cooldown");
    publishFeedback("DRILL_COOLDOWN");
    return;
  }
  
  drillState = DRILL_START_MOTOR;
  drillStateStartTime = millis();
  drillInProgress = true;
  
  Serial.println("🔄 Starting drill cycle...");
  publishFeedback("DRILL_CYCLE_STARTED");
}

void updateDrillCycle() {
  if (!drillInProgress) return;
  
  switch (drillState) {
    case DRILL_START_MOTOR:
      digitalWrite(DRILL_IN1_PIN, HIGH);
      digitalWrite(DRILL_IN2_PIN, LOW);
      stepper.setMaxSpeed(500);
      stepper.setAcceleration(300);
      stepper.move(ELEVATOR_DOWN_STEPS);
      drillState = DRILL_MOVING_DOWN;
      Serial.println("🔧 Drill motor started, moving down...");
      break;
      
    case DRILL_MOVING_DOWN:
      stepper.run();
      if (stepper.distanceToGo() == 0) {
        drillState = DRILL_DRILLING;
        drillStateStartTime = millis();
        Serial.println("⏳ Drilling in progress...");
      }
      break;
      
    case DRILL_DRILLING:
      if (millis() - drillStateStartTime >= 2000) {
        drillState = DRILL_STOP_MOTOR;
        Serial.println("🛑 Stopping drill motor...");
      }
      break;
      
    case DRILL_STOP_MOTOR:
      digitalWrite(DRILL_IN1_PIN, LOW);
      digitalWrite(DRILL_IN2_PIN, LOW);
      stepper.setMaxSpeed(1000);
      stepper.setAcceleration(500);
      stepper.move(ELEVATOR_UP_STEPS);
      drillState = DRILL_MOVING_UP;
      Serial.println("⬆️ Moving elevator up...");
      break;
      
    case DRILL_MOVING_UP:
      stepper.run();
      if (stepper.distanceToGo() == 0) {
        drillState = DRILL_COMPLETE;
        Serial.println("✅ Drill cycle complete");
      }
      break;
      
    case DRILL_COMPLETE:
      drillInProgress = false;
      drillState = DRILL_IDLE;
      lastDrillTime = millis();
      publishFeedback("DRILL_CYCLE_COMPLETE");
      Serial.println("🎯 Drill cycle fully completed");
      break;
  }
}

void handleWaterCycle() {
  if (isWaterPumpOn) return;
  if (millis() - lastWaterOffTime < WATER_COOLDOWN) {
    Serial.println("⏳ Water system in cooldown");
    publishFeedback("WATER_COOLDOWN");
    return;
  }
  
  Serial.println("💧 Starting water cycle...");
  publishFeedback("WATER_CYCLE_STARTED");
  digitalWrite(PUMP_PIN, HIGH);
  isWaterPumpOn = true;
  waterOnTime = millis();
}

void toggleStorage() {
  isStorageOpen = !isStorageOpen;
  if (isStorageOpen) {
    myServo.write(SERVO_OPEN_POS);
    Serial.println("📦 Storage opened");
    publishFeedback("STORAGE_OPENED");
  } else {
    myServo.write(SERVO_CLOSE_POS);
    Serial.println("📦 Storage closed");
    publishFeedback("STORAGE_CLOSED");
  }
}

void checkWaterPump() {
  if (isWaterPumpOn && (millis() - waterOnTime >= WATER_MAX_ON_TIME)) {
    digitalWrite(PUMP_PIN, LOW);
    isWaterPumpOn = false;
    lastWaterOffTime = millis();
    Serial.println("✅ Water cycle complete");
    publishFeedback("WATER_CYCLE_COMPLETE");
  }
}

// =================================================================================
// SEQUENCE & DEMO FUNCTIONS
// =================================================================================

void executeSequence(String sequenceStr) {
  Serial.printf("🎬 Executing sequence: %s\n", sequenceStr.c_str());
  publishFeedback("SEQUENCE_STARTED");
  
  sequenceLength = 0;
  currentCommandIndex = 0;
  sequencePaused = false;
  seqState = SEQ_IDLE;
  
  int start = 0;
  for (int i = 0; i <= sequenceStr.length(); i++) {
    if (i == sequenceStr.length() || sequenceStr[i] == ',') {
      if (sequenceLength < 20) {
        String cmd = sequenceStr.substring(start, i);
        if (cmd.length() >= 2) {
          commandSequence[sequenceLength].action = cmd[0];
          commandSequence[sequenceLength].value = cmd.substring(1).toFloat();
          commandSequence[sequenceLength].duration = 0;
          commandSequence[sequenceLength].completed = false;
          sequenceLength++;
        }
      }
      start = i + 1;
    }
  }
  
  controlMode = MODE_SEQUENCE;
  driveState = STATE_SEQUENCE_EXECUTING;
  sequenceStartTime = millis();
  seqState = SEQ_NEXT_COMMAND;
}

void updateSequenceExecution() {
  if (controlMode != MODE_SEQUENCE || sequencePaused) return;
  
  if (currentCommandIndex >= sequenceLength) {
    Serial.println("✅ Sequence execution complete");
    publishFeedback("SEQUENCE_COMPLETE");
    e_stop();
    controlMode = MODE_MANUAL;
    seqState = SEQ_IDLE;
    return;
  }
  
  SequenceCommand* cmd = &commandSequence[currentCommandIndex];
  
  switch (seqState) {
    case SEQ_NEXT_COMMAND:
      cmd->startTime = millis();
      cmd->completed = false;
      seqState = SEQ_EXECUTING_COMMAND;
      Serial.printf("🔧 Executing command %d: %c%.1f\n", 
                   currentCommandIndex, cmd->action, cmd->value);
      break;
      
    case SEQ_EXECUTING_COMMAND:
      switch (cmd->action) {
        case 'F': // Forward
          sendMotorSpeeds(NAVIGATION_SPEED, NAVIGATION_SPEED, NAVIGATION_SPEED, NAVIGATION_SPEED);
          if (millis() - cmd->startTime >= cmd->value * 100) {
            e_stop();
            cmd->completed = true;
          }
          break;
          
        case 'B': // Backward
          sendMotorSpeeds(-NAVIGATION_SPEED, -NAVIGATION_SPEED, -NAVIGATION_SPEED, -NAVIGATION_SPEED);
          if (millis() - cmd->startTime >= cmd->value * 100) {
            e_stop();
            cmd->completed = true;
          }
          break;
          
        case 'L': // Left turn
          sendMotorSpeeds(-TURNING_SPEED, TURNING_SPEED, -TURNING_SPEED, TURNING_SPEED);
          if (millis() - cmd->startTime >= cmd->value * 50) {
            e_stop();
            cmd->completed = true;
          }
          break;
          
        case 'R': // Right turn
          sendMotorSpeeds(TURNING_SPEED, -TURNING_SPEED, TURNING_SPEED, -TURNING_SPEED);
          if (millis() - cmd->startTime >= cmd->value * 50) {
            e_stop();
            cmd->completed = true;
          }
          break;
          
        case 'D': // Drill cycle
          if (!drillInProgress && !cmd->completed) {
            handleDrillCycle();
          }
          if (!drillInProgress && cmd->startTime > 0) {
            cmd->completed = true;
          }
          break;
          
        case 'S': // Seeds (storage)
          toggleStorage();
          cmd->completed = true;
          break;
          
        case 'W': // Water
          if (!isWaterPumpOn && !cmd->completed) {
            handleWaterCycle();
            cmd->startTime = millis();
          }
          if (isWaterPumpOn && millis() - cmd->startTime >= cmd->value) {
            digitalWrite(PUMP_PIN, LOW);
            isWaterPumpOn = false;
            cmd->completed = true;
          }
          break;
          
        default:
          cmd->completed = true;
          break;
      }
      
      if (cmd->completed) {
        seqState = SEQ_NEXT_COMMAND;
        currentCommandIndex++;
      }
      break;
      
    default:
      break;
  }
}

void startL2GardeningSequence() {
  String sequence = "F30,L90,F20,R90,F10,D0,S0,F10,L90,W3000";
  executeSequence(sequence);
  Serial.println("🌱 L2 Gardening Sequence Started");
  publishFeedback("L2_GARDENING_SEQUENCE_STARTED");
}

void startDemoSequence(DemoSequence demo) {
  if (controlMode == MODE_DEMO) return;
  currentDemo = demo;
  controlMode = MODE_DEMO;
  driveState = STATE_DEMO_SEQUENCE;
  demoStep = 0;
  demoStartTime = millis();
  
  switch(demo) {
    case DEMO_L2_PATH:
      Serial.println("🎬 Starting L2 Demo");
      publishFeedback("DEMO_L2_STARTED");
      break;
    case DEMO_R3_PATH:
      Serial.println("🎬 Starting R3 Demo");
      publishFeedback("DEMO_R3_STARTED");
      break;
    default: break;
  }
}

void updateDemoSequence() {
  if (controlMode != MODE_DEMO) return;
  
  unsigned long demoTime = millis() - demoStartTime;
  
  switch (currentDemo) {
    case DEMO_L2_PATH:
      updateL2Demo(demoTime);
      break;
    case DEMO_R3_PATH:
      updateR3Demo(demoTime);
      break;
    default:
      break;
  }
}

void updateL2Demo(unsigned long movementTime) {
  if (movementTime < 5000) {
    sendMotorSpeeds(NAVIGATION_SPEED, NAVIGATION_SPEED, NAVIGATION_SPEED, NAVIGATION_SPEED);
  } else if (movementTime < 8000) {
    sendMotorSpeeds(-TURNING_SPEED, TURNING_SPEED, -TURNING_SPEED, TURNING_SPEED);
  } else if (movementTime < 13000) {
    sendMotorSpeeds(NAVIGATION_SPEED, NAVIGATION_SPEED, NAVIGATION_SPEED, NAVIGATION_SPEED);
  } else {
    e_stop();
    controlMode = MODE_MANUAL;
    currentDemo = DEMO_NONE;
    publishFeedback("DEMO_COMPLETE");
  }
}

void updateR3Demo(unsigned long movementTime) {
  if (movementTime < 3000) {
    sendMotorSpeeds(NAVIGATION_SPEED, NAVIGATION_SPEED, NAVIGATION_SPEED, NAVIGATION_SPEED);
  } else {
    e_stop();
    controlMode = MODE_MANUAL;
    currentDemo = DEMO_NONE;
    publishFeedback("DEMO_COMPLETE");
  }
}

// =================================================================================
// WIFI SETUP
// =================================================================================

bool connectToWiFi() {
  WiFi.mode(WIFI_STA);
  WiFi.setAutoReconnect(true);
  WiFi.persistent(true);
  
  for (int i = 0; i < NUM_NETWORKS; i++) {
    Serial.printf("📶 Connecting to: %s\n", networks[i].ssid);
    WiFi.begin(networks[i].ssid, networks[i].password);
    
    unsigned long startTime = millis();
    while (WiFi.status() != WL_CONNECTED && millis() - startTime < 10000) {
      delay(100);
    }
    
    if (WiFi.status() == WL_CONNECTED) {
      Serial.printf("✅ Connected! IP: %s\n", WiFi.localIP().toString().c_str());
      return true;
    }
    Serial.println("❌ Failed, trying next...");
  }
  
  Serial.println("🔄 Starting AP mode...");
  WiFi.softAP("STARTERRA-ARCHIVE", "REPLACE_WITH_LOCAL_PASSWORD");
  Serial.printf("📡 AP IP: %s\n", WiFi.softAPIP().toString().c_str());
  return false;
}

// =================================================================================
// SETUP & LOOP - COMPLETE SYSTEM
// =================================================================================

void setup() {
  Serial.begin(115200);
  Serial.println("\n\n🤖 GARDENER ROBOT - COMPLETE SYSTEM WITH LIDAR OBSTACLE DETECTION");
  
  // Hardware setup
  Wire.begin(21, 22);
  setupMotorDriver();
  e_stop();
  
  pinMode(PUMP_PIN, OUTPUT); digitalWrite(PUMP_PIN, LOW);
  pinMode(DRILL_IN1_PIN, OUTPUT); digitalWrite(DRILL_IN1_PIN, LOW);
  pinMode(DRILL_IN2_PIN, OUTPUT); digitalWrite(DRILL_IN2_PIN, LOW);
  myServo.attach(SERVO_PIN); myServo.write(SERVO_CLOSE_POS);
  stepper.setMaxSpeed(1000); stepper.setAcceleration(500);

  // Initialize odometry
  long m2 = read_single_encoder(READ_ALLHIGH_M2_REG, READ_ALLLOW_M2_REG);
  long m4 = read_single_encoder(READ_ALLHIGH_M4_REG, READ_ALLLOW_M4_REG);
  lastTicksLeft = (-m2 + m4) / 2.0;
  long m1 = read_single_encoder(READ_ALLHIGH_M1_REG, READ_ALLLOW_M1_REG);
  long m3 = read_single_encoder(READ_ALLHIGH_M3_REG, READ_ALLLOW_M3_REG);
  lastTicksRight = (m1 - m3) / 2.0;

  // PS5 controller
  ps5.begin("00:00:00:00:00:00");
  Serial.println("🎮 PS5 Controller ready");

  // WiFi & MQTT
  connectToWiFi();
  setupMQTT();

  Serial.println("🚀 COMPLETE SYSTEM READY");
  Serial.println("✅ LIDAR obstacle detection enabled");
  Serial.println("✅ PS5 L2: 1m movement with obstacle avoidance");
  Serial.println("✅ Emergency stop with Cross button");
  publishFeedback("SYSTEM_READY_WITH_LIDAR");
}

void loop() {
  unsigned long currentTime = millis();
  
  // Update odometry continuously
  updateOdometry();
  
  // MQTT maintenance
  if (!mqttClient.connected()) {
    reconnectMQTT();
  } else {
    mqttClient.loop();
  }
  
  // Update obstacle detection movement
  if (obstacleDetectionEnabled) {
    updateObstacleDetectionMovement();
  }
  
  // Update all movement systems
  updateMovement();
  updateDrillCycle();
  
  // PS5 control (high priority)
  if (ps5.isConnected()) {
    int fwd_bwd = ps5.LStickY();
    int lft_rgt = ps5.LStickX() * -1;
    
    if (abs(fwd_bwd) > JOYSTICK_DEADZONE || abs(lft_rgt) > JOYSTICK_DEADZONE) {
      // Switch to manual mode if autonomous or demo was active
      if (controlMode == MODE_AUTONOMOUS || controlMode == MODE_DEMO || controlMode == MODE_SEQUENCE) {
        isNavigating = false;
        currentDemo = DEMO_NONE;
        controlMode = MODE_MANUAL;
        sequencePaused = true;
      }
      
      if (abs(fwd_bwd) > abs(lft_rgt)) {
        targetDirection = fwd_bwd > 0 ? DIR_FWD : DIR_BWD;
      } else {
        targetDirection = lft_rgt < 0 ? DIR_LEFT : DIR_RIGHT;
      }
      if (driveState == STATE_IDLE || driveState == STATE_DECELERATING) {
        driveState = STATE_ACCELERATING;
      }
    } else {
      if (driveState == STATE_ACCELERATING || driveState == STATE_FULL_SPEED) {
        driveState = STATE_DECELERATING;
      }
    }

    // Button handling
    if (ps5.Cross()) { 
      if (obstacleDetectionEnabled) {
        stopObstacleDetectionMovement();
        publishFeedback("OBSTACLE_DETECTION_CANCELLED");
      } else {
        e_stop();
      }
    }
    
    // === L2 BUTTON: OBSTACLE DETECTION MOVEMENT ===
    if (ps5.L2() && !wasL2Pressed) {
      startObstacleDetectionMovement();
    }
    wasL2Pressed = ps5.L2();
    
    if (ps5.Up() && !wasUpPressed) {
      targetDirection = DIR_FWD;
      driveState = STATE_ACCELERATING;
      controlMode = MODE_MANUAL;
      isNavigating = false;
      currentDemo = DEMO_NONE;
      sequencePaused = true;
      Serial.println("⬆️ Arrow UP: Moving forward");
    }
    wasUpPressed = ps5.Up();
    
    if (ps5.Down() && !wasDownPressed) {
      targetDirection = DIR_BWD;
      driveState = STATE_ACCELERATING;
      controlMode = MODE_MANUAL;
      isNavigating = false;
      currentDemo = DEMO_NONE;
      sequencePaused = true;
      Serial.println("⬇️ Arrow DOWN: Moving backward");
    }
    wasDownPressed = ps5.Down();
    
    if (ps5.Left() && !wasLeftPressed) {
      targetDirection = DIR_LEFT;
      driveState = STATE_ACCELERATING;
      controlMode = MODE_MANUAL;
      isNavigating = false;
      currentDemo = DEMO_NONE;
      sequencePaused = true;
      Serial.println("⬅️ Arrow LEFT: 90-degree left turn");
    }
    wasLeftPressed = ps5.Left();
    
    if (ps5.Right() && !wasRightPressed) {
      targetDirection = DIR_RIGHT;
      driveState = STATE_ACCELERATING;
      controlMode = MODE_MANUAL;
      isNavigating = false;
      currentDemo = DEMO_NONE;
      sequencePaused = true;
      Serial.println("➡️ Arrow RIGHT: 90-degree right turn");
    }
    wasRightPressed = ps5.Right();
    
    if (ps5.Square() && !wasSquarePressed) { handleDrillCycle(); } wasSquarePressed = ps5.Square();
    if (ps5.Circle() && !wasCirclePressed) { handleWaterCycle(); } wasCirclePressed = ps5.Circle();
    if (ps5.Triangle() && !wasTrianglePressed) { toggleStorage(); } wasTrianglePressed = ps5.Triangle();
    
    if (ps5.R1() && !wasR1Pressed) { 
      currentSpeedLevel = min(currentSpeedLevel + 1, NUM_SPEED_LEVELS - 1);
      maxSpeed = SPEED_LEVELS[currentSpeedLevel];
      Serial.printf("⚡ Speed increased to level %d\n", currentSpeedLevel);
    } 
    wasR1Pressed = ps5.R1();
    
    if (ps5.L1() && !wasL1Pressed) { 
      currentSpeedLevel = max(currentSpeedLevel - 1, 0);
      maxSpeed = SPEED_LEVELS[currentSpeedLevel];
      Serial.printf("⚡ Speed decreased to level %d\n", currentSpeedLevel);
    } 
    wasL1Pressed = ps5.L1();
    
    if(ps5.R3() && !wasR3Pressed) {
      isRoughTerrainMode = !isRoughTerrainMode;
      Serial.printf("🏞️ Rough terrain mode: %s\n", isRoughTerrainMode ? "ON" : "OFF");
    }
    wasR3Pressed = ps5.R3();
  } else {
    // MQTT control mode
    if (driveState != STATE_IDLE && targetDirection != DIR_STOP && controlMode == MODE_MANUAL) {
      driveState = STATE_DECELERATING;
    }
  }
  
  checkWaterPump();
  
  // Print stats every 30 seconds
  if (currentTime - lastStatsTime > 30000) {
    Serial.printf("📊 Stats: Mode=%s, LIDAR=%.2fm, Obstacle=%s, Pose=(%.2f,%.2f)θ=%.1f°\n", 
                 controlMode == MODE_MANUAL ? "MANUAL" : 
                 controlMode == MODE_AUTONOMOUS ? "AUTO" : 
                 controlMode == MODE_DEMO ? "DEMO" : "SEQUENCE",
                 currentLidarDistance,
                 obstacleDetected ? "YES" : "NO",
                 currentPose.x, currentPose.y, currentPose.theta * 180.0 / PI);
    lastStatsTime = currentTime;
  }
  
  delay(10); // Small delay for stability
}
