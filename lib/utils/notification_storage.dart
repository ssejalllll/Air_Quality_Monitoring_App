import 'package:shared_preferences/shared_preferences.dart';
import 'dart:convert';

class NotificationStorage {
  static const String _storageKey = 'notification_history';
  static const String _unreadKey = 'unread_notifications';

  // Save a notification
  static Future<void> saveNotification({
    required String title,
    required String body,
    required String type,
    String? location,
    int? aqi,
    double? oldTemp,
    double? newTemp,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    
    // Get existing notifications
    final existingJson = prefs.getString(_storageKey) ?? '[]';
    final List<dynamic> existing = json.decode(existingJson);
    
    // Create new notification
    final Map<String, dynamic> newNotification = {
      'id': DateTime.now().millisecondsSinceEpoch,
      'title': title,
      'body': body,
      'type': type,
      'timestamp': DateTime.now().toIso8601String(),
      'read': false,
      if (location != null) 'location': location,
      if (aqi != null) 'aqi': aqi,
      if (oldTemp != null) 'oldTemp': oldTemp,
      if (newTemp != null) 'newTemp': newTemp,
    };
    
    // Add to list (newest first)
    existing.insert(0, newNotification);
    
    // Keep only last 100 notifications
    final List<dynamic> limited = existing.length > 100 
      ? existing.sublist(0, 100) 
      : existing;
    
    // Save back
    await prefs.setString(_storageKey, json.encode(limited));
    
    // Update unread count
    await _updateUnreadCount(prefs);
  }

  // Get all notifications
  static Future<List<Map<String, dynamic>>> getNotifications() async {
    final prefs = await SharedPreferences.getInstance();
    final jsonString = prefs.getString(_storageKey) ?? '[]';
    final List<dynamic> jsonList = json.decode(jsonString);
    
    return jsonList.map<Map<String, dynamic>>((item) {
      return Map<String, dynamic>.from(item);
    }).toList();
  }

  // Get unread count
  static Future<int> getUnreadCount() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getInt(_unreadKey) ?? 0;
  }

  // Clear all notifications
  static Future<void> clearAll() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_storageKey);
    await prefs.remove(_unreadKey);
  }

  // Mark all as read
  static Future<void> markAllAsRead() async {
    final prefs = await SharedPreferences.getInstance();
    final notifications = await getNotifications();
    
    for (var notification in notifications) {
      notification['read'] = true;
    }
    
    await prefs.setString(_storageKey, json.encode(notifications));
    await prefs.setInt(_unreadKey, 0);
  }

  // Update unread count
  static Future<void> _updateUnreadCount(SharedPreferences prefs) async {
    final notifications = await getNotifications();
    final unreadCount = notifications.where((n) => n['read'] == false).length;
    await prefs.setInt(_unreadKey, unreadCount);
  }
}