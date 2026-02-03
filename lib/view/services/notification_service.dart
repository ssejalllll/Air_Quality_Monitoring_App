import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:aqi/utils/notification_storage.dart';

class NotificationService {
  static final NotificationService _instance = NotificationService._internal();
  factory NotificationService() => _instance;
  NotificationService._internal();

  late FlutterLocalNotificationsPlugin _notificationsPlugin;

  Future<void> initialize() async {
    _notificationsPlugin = FlutterLocalNotificationsPlugin();

    // Android initialization
    final AndroidInitializationSettings initializationSettingsAndroid =
        AndroidInitializationSettings('@mipmap/ic_launcher');
    
    final InitializationSettings initializationSettings = InitializationSettings(
      android: initializationSettingsAndroid,
    );

    // Initialize with correct syntax
    await _notificationsPlugin.initialize(
      settings: initializationSettings,
      onDidReceiveNotificationResponse: (NotificationResponse response) {
        print('Notification clicked: ${response.payload}');
      },
    );

    // Create Android notification channel with sound and vibration
    final AndroidNotificationChannel channel = AndroidNotificationChannel(
      'weather_alerts_channel',
      'Weather Alerts',
      description: 'Notifications for weather changes and alerts',
      importance: Importance.high,
      playSound: true,
      enableVibration: true,
    );

    await _notificationsPlugin
        .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>()
        ?.createNotificationChannel(channel);
        
    print('✅ NotificationService initialized');
  }

  // Base method to show weather alert
  Future<void> showWeatherAlert({
    required String title,
    required String body,
    required String type,
    String? location,
    int? aqi,
    double? oldTemp,
    double? newTemp,
  }) async {
    final AndroidNotificationDetails androidPlatformChannelSpecifics =
        AndroidNotificationDetails(
      'weather_alerts_channel',
      'Weather Alerts',
      channelDescription: 'Notifications for weather changes and alerts',
      importance: Importance.max,
      priority: Priority.high,
      ticker: 'ticker',
      playSound: true,
      enableVibration: true,
    );

    final NotificationDetails platformChannelSpecifics =
        NotificationDetails(android: androidPlatformChannelSpecifics);

    // Show notification
    await _notificationsPlugin.show(
      id: DateTime.now().millisecondsSinceEpoch.remainder(100000).toInt(),
      title: title,
      body: body,
      notificationDetails: platformChannelSpecifics,
      payload: type,
    );
    
    print('📱 Notification sent to phone: $title');
    
    // ✅ SAVE TO HISTORY
    await NotificationStorage.saveNotification(
      title: title,
      body: body,
      type: type,
      location: location,
      aqi: aqi,
      oldTemp: oldTemp,
      newTemp: newTemp,
    );
  }

  // Temperature change alert
  Future<void> showTemperatureChange(double oldTemp, double newTemp, String location) async {
    final diff = newTemp - oldTemp;
    final emoji = diff >= 0 ? '🌡️📈' : '🌡️📉';
    final changeType = diff >= 0 ? 'increased' : 'decreased';
    
    final title = '$emoji Temperature Change Alert';
    final body = 'Temperature in $location $changeType from ${oldTemp.toStringAsFixed(1)}°C '
          'to ${newTemp.toStringAsFixed(1)}°C';

    await showWeatherAlert(
      title: title,
      body: body,
      type: 'temperature_change',
      location: location,
      oldTemp: oldTemp,
      newTemp: newTemp,
    );
  }

  // AQI alert
  Future<void> showAQIAlert(int aqi, String location) async {
    String severity;
    String emoji;
    
    if (aqi <= 50) {
      severity = 'Good';
      emoji = '✅';
    } else if (aqi <= 100) {
      severity = 'Moderate';
      emoji = '⚠️';
    } else if (aqi <= 150) {
      severity = 'Unhealthy for Sensitive Groups';
      emoji = '😷';
    } else if (aqi <= 200) {
      severity = 'Unhealthy';
      emoji = '🚫';
    } else if (aqi <= 300) {
      severity = 'Very Unhealthy';
      emoji = '🔴';
    } else {
      severity = 'Hazardous';
      emoji = '☠️';
    }

    final title = '$emoji Air Quality Alert';
    final body = 'AQI in $location is $aqi ($severity). Take precautions.';

    await showWeatherAlert(
      title: title,
      body: body,
      type: 'aqi_alert',
      location: location,
      aqi: aqi,
    );
  }

  // Weather warning
  Future<void> showWeatherWarning(String warning, String location) async {
    final title = '⚠️ Weather Warning in $location';
    final body = warning;

    await showWeatherAlert(
      title: title,
      body: body,
      type: 'weather_warning',
      location: location,
    );
  }

  // Rain alert
  Future<void> showRainAlert(String location, int chance, int duration) async {
    final title = '🌧️ Rain Alert in $location';
    final body = '$chance% chance of rain for next $duration hours.';

    await showWeatherAlert(
      title: title,
      body: body,
      type: 'rain_alert',
      location: location,
    );
  }

  // Storm alert
  Future<void> showStormAlert(String location, String intensity) async {
    final title = '⛈️ Storm Alert in $location';
    final body = '$intensity storm expected. Stay indoors.';

    await showWeatherAlert(
      title: title,
      body: body,
      type: 'storm_alert',
      location: location,
    );
  }

  // Test method
  Future<void> sendTestNotification() async {
    final title = '🔔 Test Notification';
    final body = 'Notification service is working correctly!';

    await showWeatherAlert(
      title: title,
      body: body,
      type: 'test',
    );
  }
  
  // Send welcome notification
  Future<void> sendWelcomeNotification() async {
    final title = '🌤️ Welcome to Air Guard!';
    final body = 'Weather and AQI alerts are now active. Stay safe!';

    await showWeatherAlert(
      title: title,
      body: body,
      type: 'welcome',
    );
  }
  
  // Send daily summary
  Future<void> sendDailySummary({
    required String location,
    required int avgAqi,
    required double minTemp,
    required double maxTemp,
    required String weatherCondition,
  }) async {
    final title = '📊 Daily Weather Summary for $location';
    final body = 'AQI: $avgAqi | Temp: ${minTemp.toStringAsFixed(1)}°C - ${maxTemp.toStringAsFixed(1)}°C | $weatherCondition';

    await showWeatherAlert(
      title: title,
      body: body,
      type: 'daily_summary',
      location: location,
      aqi: avgAqi,
    );
  }
  
  // Get notification history
  Future<List<Map<String, dynamic>>> getNotificationHistory() async {
    return await NotificationStorage.getNotifications();
  }
  
  // Clear notification history
  Future<void> clearNotificationHistory() async {
    await NotificationStorage.clearAll();
  }
  
  // Get unread count
  Future<int> getUnreadCount() async {
    return await NotificationStorage.getUnreadCount();
  }
}