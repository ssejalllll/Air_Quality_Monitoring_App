import 'package:aqi/view/services/notification_service.dart';
import 'package:flutter/material.dart';

class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({Key? key}) : super(key: key);

  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  List<Map<String, dynamic>> _notifications = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadNotifications();
  }

  Future<void> _loadNotifications() async {
    setState(() => _isLoading = true);
    
    try {
      final history = await NotificationService().getNotificationHistory();
      setState(() {
        _notifications = history;
        _isLoading = false;
      });
      print('✅ Loaded ${_notifications.length} real notifications');
    } catch (e) {
      print('❌ Error loading: $e');
      setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Notifications (${_notifications.length})'),
        backgroundColor: Color(0xFF1E88E5),
        actions: [
          IconButton(
            icon: Icon(Icons.refresh),
            onPressed: _loadNotifications,
            tooltip: 'Refresh',
          ),
          if (_notifications.isNotEmpty)
            IconButton(
              icon: Icon(Icons.delete_sweep),
              onPressed: () async {
                await NotificationService().clearNotificationHistory();
                _loadNotifications();
              },
              tooltip: 'Clear All',
            ),
        ],
      ),
      body: _isLoading
          ? Center(child: CircularProgressIndicator())
          : _notifications.isEmpty
              ? Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.notifications_off, size: 80, color: Colors.grey),
                      SizedBox(height: 20),
                      Text(
                        'No notifications yet',
                        style: TextStyle(fontSize: 18, color: Colors.grey),
                      ),
                      SizedBox(height: 10),
                      Text(
                        'Weather alerts will appear here',
                        style: TextStyle(color: Colors.grey),
                      ),
                      SizedBox(height: 20),
                      ElevatedButton(
                        onPressed: () async {
                          await NotificationService().sendTestNotification();
                          _loadNotifications();
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Color(0xFF1E88E5),
                        ),
                        child: Text('Send Test Notification'),
                      ),
                    ],
                  ),
                )
              : ListView.builder(
                  itemCount: _notifications.length,
                  itemBuilder: (context, index) {
                    final notification = _notifications[index];
                    return _buildNotificationItem(notification);
                  },
                ),
      floatingActionButton: FloatingActionButton(
        onPressed: () async {
          // Send a test temperature alert
          await NotificationService().showTemperatureChange(25.0, 30.5, "Pune");
          _loadNotifications();
        },
        backgroundColor: Color(0xFF1E88E5),
        child: Icon(Icons.add_alert),
      ),
    );
  }

  Widget _buildNotificationItem(Map<String, dynamic> notification) {
    return Card(
      margin: EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: _getColor(notification['type']).withOpacity(0.2),
          child: Icon(
            _getIcon(notification['type']),
            color: _getColor(notification['type']),
          ),
        ),
        title: Text(
          notification['title']?.toString() ?? 'Notification',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(height: 4),
            Text(notification['body']?.toString() ?? ''),
            SizedBox(height: 8),
            Row(
              children: [
                Icon(Icons.access_time, size: 14, color: Colors.grey),
                SizedBox(width: 4),
                Text(
                  _formatTime(notification['timestamp'] ?? notification['time']),
                  style: TextStyle(fontSize: 12, color: Colors.grey),
                ),
                SizedBox(width: 10),
                Container(
                  padding: EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                  decoration: BoxDecoration(
                    color: _getColor(notification['type']).withOpacity(0.1),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    _getTypeText(notification['type']),
                    style: TextStyle(
                      fontSize: 10,
                      color: _getColor(notification['type']),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
        onTap: () {
          _showNotificationDetails(notification);
        },
      ),
    );
  }

  String _formatTime(dynamic timestamp) {
    if (timestamp == null) return 'Recently';
    
    try {
      DateTime time;
      
      if (timestamp is String) {
        time = DateTime.parse(timestamp);
      } else if (timestamp is DateTime) {
        time = timestamp;
      } else {
        return 'Recently';
      }
      
      final now = DateTime.now();
      final difference = now.difference(time);
      
      if (difference.inDays > 0) {
        return '${difference.inDays}d ago';
      } else if (difference.inHours > 0) {
        return '${difference.inHours}h ago';
      } else if (difference.inMinutes > 0) {
        return '${difference.inMinutes}m ago';
      } else {
        return 'Just now';
      }
    } catch (e) {
      return 'Recently';
    }
  }

  IconData _getIcon(String? type) {
    switch (type) {
      case 'aqi_alert':
        return Icons.air;
      case 'temperature_change':
        return Icons.thermostat;
      case 'weather_warning':
        return Icons.warning;
      case 'rain_alert':
        return Icons.water_drop;
      case 'storm_alert':
        return Icons.thunderstorm;
      case 'daily_summary':
        return Icons.summarize;
      case 'welcome':
        return Icons.waving_hand;
      default:
        return Icons.notifications;
    }
  }

  Color _getColor(String? type) {
    switch (type) {
      case 'aqi_alert':
        return Colors.orange;
      case 'temperature_change':
        return Colors.red;
      case 'weather_warning':
        return Colors.purple;
      case 'rain_alert':
        return Colors.blue;
      case 'storm_alert':
        return Colors.deepPurple;
      case 'daily_summary':
        return Colors.green;
      case 'welcome':
        return Colors.blue;
      default:
        return Colors.blue;
    }
  }

  String _getTypeText(String? type) {
    if (type == null) return 'Alert';
    
    return type
        .replaceAll('_', ' ')
        .replaceAll('aqi', 'AQI')
        .replaceAll('alert', '')
        .trim();
  }

  void _showNotificationDetails(Map<String, dynamic> notification) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Row(
          children: [
            Icon(_getIcon(notification['type']), 
                 color: _getColor(notification['type'])),
            SizedBox(width: 10),
            Text('Notification Details'),
          ],
        ),
        content: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                notification['title']?.toString() ?? '',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
              SizedBox(height: 15),
              Text(
                notification['body']?.toString() ?? '',
                style: TextStyle(fontSize: 16),
              ),
              SizedBox(height: 20),
              Divider(),
              SizedBox(height: 10),
              if (notification['location'] != null)
                _buildDetailRow('📍 Location', notification['location']),
              if (notification['aqi'] != null)
                _buildDetailRow('🌫️ AQI', notification['aqi'].toString()),
              if (notification['oldTemp'] != null && notification['newTemp'] != null)
                _buildDetailRow(
                  '🌡️ Temperature',
                  '${notification['oldTemp']}°C → ${notification['newTemp']}°C'
                ),
              _buildDetailRow(
                '📁 Type',
                _getTypeText(notification['type'])
              ),
              _buildDetailRow(
                '🕒 Time',
                _formatTime(notification['timestamp'] ?? notification['time'])
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text('Close'),
          ),
        ],
      ),
    );
  }

  Widget _buildDetailRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '$label: ',
            style: TextStyle(fontWeight: FontWeight.bold, color: Colors.grey),
          ),
          Expanded(
            child: Text(
              value,
              style: TextStyle(color: Colors.black87),
            ),
          ),
        ],
      ),
    );
  }
}