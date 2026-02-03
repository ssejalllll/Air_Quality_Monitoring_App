import 'dart:math' as math;
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_spinkit/flutter_spinkit.dart';
import 'package:intl/intl.dart';

// ---------------- DASHBOARD SCREEN ----------------
class AqiDashboardScreen extends StatefulWidget {
  const AqiDashboardScreen({super.key});

  @override
  _AqiDashboardScreenState createState() => _AqiDashboardScreenState();
}

class _AqiDashboardScreenState extends State<AqiDashboardScreen> 
    with SingleTickerProviderStateMixin {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  bool _loading = true;
  bool _firebaseError = false;

  late AnimationController _animationController;
  late Animation<double> _fadeAnimation;

  List<Map<String, dynamic>> healthCards = [];
  List<Map<String, dynamic>> aqiMetrics = [];
  List<Map<String, dynamic>> recommendations = [];
  List<Map<String, dynamic>> dosDonts = [];
  List<Map<String, dynamic>> news = [];

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1000),
    );
    _fadeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _animationController, curve: Curves.easeInOut),
    );

    _initializeAndFetchData();
  }

  Future<void> _initializeAndFetchData() async {
    try {
      await _initializeCollectionsIfNotExists();
      await _fetchAllData();
      _firebaseError = false;
    } catch (e) {
      print('Firebase error: $e');
      _firebaseError = true;
      _useSampleData();
    }
    
    setState(() {
      _loading = false;
    });
    _animationController.forward();
  }

  Future<void> _initializeCollectionsIfNotExists() async {
    try {
      // Health Cards
      CollectionReference healthRef = _firestore.collection('health_cards');
      var healthSnapshot = await healthRef.limit(1).get();
      if (healthSnapshot.docs.isEmpty) {
        List<Map<String, dynamic>> defaultCards = [
          {'title': 'AQI Basics','subtitle': 'Understanding Air Quality','icon': 'air','color': '#4CAF50','description': 'AQI measures air pollution levels. Lower is better.','value': '0-50','unit': 'Good Range','animation': 'bubbles','order': 1},
          {'title': 'Health Impact','subtitle': 'How AQI affects you','icon': 'favorite','color': '#FF5252','description': 'High AQI can cause breathing issues and fatigue.','value': '>150','unit': 'Unhealthy','animation': 'heartbeat','order': 2},
          {'title': 'Air Pollution','subtitle': 'Know the pollutants','icon': 'cloud','color': '#2196F3','description': 'PM2.5, PM10, CO, NO2 affect health.','value': 'Varies','unit': 'µg/m³','animation': 'cloudy','order': 3},
          {'title': 'Protect Yourself','subtitle': 'Tips & Precautions','icon': 'masks','color': '#FF9800','description': 'Use masks, purifiers, and avoid outdoors during high AQI.','value': 'N/A','unit': '','animation': 'mask','order': 4},
          {'title': 'Air Quality Index','subtitle': 'Realtime updates','icon': 'update','color': '#9C27B0','description': 'Track AQI in your area in real-time.','value': 'N/A','unit': '','animation': 'update','order': 5},
        ];
        WriteBatch batch = _firestore.batch();
        for (var card in defaultCards) {
          batch.set(healthRef.doc(), card);
        }
        await batch.commit();
      }

      // AQI Metrics
      CollectionReference metricsRef = _firestore.collection('aqi_metrics');
      var metricsSnapshot = await metricsRef.limit(1).get();
      if (metricsSnapshot.docs.isEmpty) {
        List<Map<String, dynamic>> defaultMetrics = [
          {'label': 'PM2.5','value': 42,'unit': 'µg/m³','order': 1, 'icon': 'particulate', 'trend': 'up', 'severity': 'moderate'},
          {'label': 'PM10','value': 55,'unit': 'µg/m³','order': 2, 'icon': 'dust', 'trend': 'stable', 'severity': 'low'},
          {'label': 'CO','value': 0.8,'unit': 'ppm','order': 3, 'icon': 'co', 'trend': 'down', 'severity': 'good'},
          {'label': 'NO2','value': 20,'unit': 'ppb','order': 4, 'icon': 'no2', 'trend': 'up', 'severity': 'moderate'},
          {'label': 'Humidity','value': 65,'unit': '%','order': 5, 'icon': 'humidity', 'trend': 'stable', 'severity': 'good'},
          {'label': 'Wind Speed','value': 5,'unit': 'km/h','order': 6, 'icon': 'wind', 'trend': 'stable', 'severity': 'good'},
        ];
        WriteBatch batch = _firestore.batch();
        for (var m in defaultMetrics) batch.set(metricsRef.doc(), m);
        await batch.commit();
      }

      // Recommendations
      CollectionReference recRef = _firestore.collection('recommendations');
      var recSnapshot = await recRef.limit(1).get();
      if (recSnapshot.docs.isEmpty) {
        List<Map<String, dynamic>> recs = [
          {'title': 'Reduce Outdoor Activity','description': 'Avoid long exposure during high AQI.','minAqi': 100, 'icon': 'outdoor', 'priority': 1},
          {'title': 'Use Air Purifier','description': 'Keep indoor air clean during high pollution.','minAqi': 150, 'icon': 'purifier', 'priority': 2},
          {'title': 'Keep Windows Closed','description': 'Prevent outdoor pollutants from entering.','minAqi': 120, 'icon': 'window', 'priority': 3},
          {'title': 'Stay Hydrated','description': 'Drink plenty of water to help your body cope.','minAqi': 80, 'icon': 'water', 'priority': 4},
        ];
        WriteBatch batch = _firestore.batch();
        for (var r in recs) batch.set(recRef.doc(), r);
        await batch.commit();
      }

      // Dos & Don'ts
      CollectionReference ddRef = _firestore.collection('dos_donts');
      var ddSnapshot = await ddRef.limit(1).get();
      if (ddSnapshot.docs.isEmpty) {
        List<Map<String, dynamic>> ddList = [
          {'type': 'do','text': 'Wear N95 mask outdoors','minAqi': 120, 'icon': 'mask'},
          {'type': 'do','text': 'Keep windows closed during high AQI','minAqi': 100, 'icon': 'home'},
          {'type': 'do','text': 'Use air purifiers at home','minAqi': 150, 'icon': 'purifier'},
          {'type': 'dont','text': 'Avoid morning walks','minAqi': 120, 'icon': 'walk'},
          {'type': 'dont','text': 'Do not burn waste at home','minAqi': 150, 'icon': 'fire'},
          {'type': 'dont','text': 'Avoid outdoor exercises','minAqi': 100, 'icon': 'exercise'},
        ];
        WriteBatch batch = _firestore.batch();
        for (var item in ddList) batch.set(ddRef.doc(), item);
        await batch.commit();
      }

      // News
      CollectionReference newsRef = _firestore.collection('news');
      var newsSnapshot = await newsRef.limit(1).get();
      if (newsSnapshot.docs.isEmpty) {
        List<Map<String, dynamic>> newsList = [
          {'title': 'AQI Hits 200 in Delhi','description': 'Air pollution reaches hazardous levels. Officials advise staying indoors.','date': Timestamp.now(), 'category': 'alert', 'source': 'Air Quality Dept'},
          {'title': 'Tips to Reduce Indoor Pollution','description': 'How to protect yourself from smog and improve indoor air quality.','date': Timestamp.now(), 'category': 'tips', 'source': 'Health Ministry'},
          {'title': 'New Pollution Control Measures','description': 'Government announces new initiatives to combat air pollution.','date': Timestamp.now(), 'category': 'policy', 'source': 'Environment Ministry'},
        ];
        WriteBatch batch = _firestore.batch();
        for (var n in newsList) batch.set(newsRef.doc(), n);
        await batch.commit();
      }
    } catch (e) {
      print('Error initializing collections: $e');
      throw e;
    }
  }

  Future<void> _fetchAllData() async {
    try {
      var hcSnapshot = await _firestore.collection('health_cards').orderBy('order').get();
      healthCards = hcSnapshot.docs.map((e) => e.data() as Map<String, dynamic>).toList();

      var mSnapshot = await _firestore.collection('aqi_metrics').orderBy('order').get();
      aqiMetrics = mSnapshot.docs.map((e) => e.data() as Map<String, dynamic>).toList();

      var rSnapshot = await _firestore.collection('recommendations').orderBy('priority').get();
      recommendations = rSnapshot.docs.map((e) => e.data() as Map<String, dynamic>).toList();

      var ddSnapshot = await _firestore.collection('dos_donts').get();
      dosDonts = ddSnapshot.docs.map((e) => e.data() as Map<String, dynamic>).toList();

      var nSnapshot = await _firestore.collection('news').orderBy('date', descending: true).limit(3).get();
      news = nSnapshot.docs.map((e) => e.data() as Map<String, dynamic>).toList();
    } catch (e) {
      print('Error fetching data: $e');
      throw e;
    }
  }

  void _useSampleData() {
    healthCards = [
      {'title': 'AQI Basics','subtitle': 'Understanding Air Quality','icon': 'air','color': '#4CAF50','description': 'AQI measures air pollution levels. Lower is better.','value': '0-50','unit': 'Good Range','animation': 'bubbles','order': 1},
      {'title': 'Health Impact','subtitle': 'How AQI affects you','icon': 'favorite','color': '#FF5252','description': 'High AQI can cause breathing issues and fatigue.','value': '>150','unit': 'Unhealthy','animation': 'heartbeat','order': 2},
      {'title': 'Air Pollution','subtitle': 'Know the pollutants','icon': 'cloud','color': '#2196F3','description': 'PM2.5, PM10, CO, NO2 affect health.','value': 'Varies','unit': 'µg/m³','animation': 'cloudy','order': 3},
    ];
    
    aqiMetrics = [
      {'label': 'PM2.5','value': 42,'unit': 'µg/m³','order': 1, 'icon': 'particulate', 'trend': 'up', 'severity': 'moderate'},
      {'label': 'PM10','value': 55,'unit': 'µg/m³','order': 2, 'icon': 'dust', 'trend': 'stable', 'severity': 'low'},
      {'label': 'CO','value': 0.8,'unit': 'ppm','order': 3, 'icon': 'co', 'trend': 'down', 'severity': 'good'},
      {'label': 'Humidity','value': 65,'unit': '%','order': 5, 'icon': 'humidity', 'trend': 'stable', 'severity': 'good'},
    ];
    
    recommendations = [
      {'title': 'Reduce Outdoor Activity','description': 'Avoid long exposure during high AQI.','minAqi': 100, 'icon': 'outdoor', 'priority': 1},
      {'title': 'Use Air Purifier','description': 'Keep indoor air clean during high pollution.','minAqi': 150, 'icon': 'purifier', 'priority': 2},
    ];
    
    dosDonts = [
      {'type': 'do','text': 'Wear N95 mask outdoors','minAqi': 120, 'icon': 'mask'},
      {'type': 'dont','text': 'Avoid morning walks','minAqi': 120, 'icon': 'walk'},
    ];
    
    news = [
      {'title': 'AQI Updates','description': 'Check local air quality regularly for updates.','date': Timestamp.now(), 'category': 'alert', 'source': 'Local Authorities'},
    ];
  }

  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
  }

  Widget _buildHeader() => Container(
    padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 8),
    decoration: BoxDecoration(
      gradient: LinearGradient(
        colors: [Colors.blue[50]!, Colors.blue[100]!],
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
      ),
      borderRadius: BorderRadius.circular(16),
      boxShadow: [
        BoxShadow(
          color: Colors.blue[100]!,
          blurRadius: 10,
          spreadRadius: 2,
        ),
      ],
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(Icons.air, color: Colors.blue[800], size: 28),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Air Quality Dashboard',
                    style: TextStyle(
                      fontSize: 22, 
                      fontWeight: FontWeight.bold, 
                      color: Colors.blue[900],
                      letterSpacing: -0.5,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Realtime AQI & Health Insights • Updated Just Now',
                    style: TextStyle(
                      fontSize: 13, 
                      color: Colors.blue[700],
                    ),
                  ),
                ],
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: Colors.blue[800],
                borderRadius: BorderRadius.circular(20),
              ),
              child: Row(
                children: [
                  Icon(Icons.circle, color: Colors.green[300], size: 12),
                  const SizedBox(width: 6),
                  Text(
                    'LIVE',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        if (_firebaseError)
          Container(
            margin: const EdgeInsets.only(top: 12),
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: Colors.orange[50],
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.orange, width: 1.5),
            ),
            child: Row(
              children: [
                Icon(Icons.warning_amber_rounded, color: Colors.orange[800], size: 20),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'Using sample data - Firebase connection issue',
                    style: TextStyle(
                      fontSize: 13, 
                      color: Colors.orange[800],
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              ],
            ),
          ),
      ],
    ),
  );

  Widget _buildSectionHeader(String title, String subtitle, IconData icon, Color color) => Container(
    margin: const EdgeInsets.symmetric(vertical: 8),
    child: Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: color.withOpacity(0.1),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icon, color: color, size: 24),
            ),
            const SizedBox(width: 12),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 18,
                    color: Colors.grey[800],
                  ),
                ),
                Text(
                  subtitle,
                  style: TextStyle(
                    fontSize: 12,
                    color: Colors.grey[600],
                  ),
                ),
              ],
            ),
          ],
        ),
        Text(
          '${healthCards.length} items',
          style: TextStyle(
            fontSize: 12,
            color: Colors.grey[500],
          ),
        ),
      ],
    ),
  );

  Widget _buildPollutantCard(Map<String, dynamic> metric, int index) {
    Color severityColor = _getSeverityColor(metric['severity'] ?? 'good');
    IconData trendIcon = _getTrendIcon(metric['trend'] ?? 'stable');
    Color trendColor = _getTrendColor(metric['trend'] ?? 'stable');
    
    return Card(
      elevation: 4,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
      ),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              severityColor.withOpacity(0.1),
              severityColor.withOpacity(0.05),
            ],
          ),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Container(
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(
                    color: severityColor.withOpacity(0.2),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Icon(
                    _getPollutantIcon(metric['icon'] ?? ''),
                    color: severityColor,
                    size: 20,
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: trendColor.withOpacity(0.2),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    children: [
                      Icon(trendIcon, size: 14, color: trendColor),
                      const SizedBox(width: 4),
                      Text(
                        _getTrendText(metric['trend'] ?? 'stable'),
                        style: TextStyle(
                          fontSize: 11,
                          color: trendColor,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              metric['label'] ?? '',
              style: TextStyle(
                fontWeight: FontWeight.w600,
                fontSize: 14,
                color: Colors.grey[700], 
              ),
            ),
            const SizedBox(height: 8),
            Row(
              crossAxisAlignment: CrossAxisAlignment.baseline,
              textBaseline: TextBaseline.alphabetic,
              children: [
                Text(
                  '${metric['value'] ?? '-'}',
                  style: TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                    color: severityColor,
                  ),
                ),
                const SizedBox(width: 4),
                Text(
                  metric['unit'] ?? '',
                  style: TextStyle(
                    fontSize: 12,
                    color: Colors.grey[600],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            LinearProgressIndicator(
              value: _getPollutantProgress(metric['value'] ?? 0, metric['label'] ?? ''),
              backgroundColor: Colors.grey[200],
              color: severityColor,
              minHeight: 4,
              borderRadius: BorderRadius.circular(2),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildRecommendationCard(Map<String, dynamic> r) => Card(
    elevation: 2,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(16),
    ),
    child: Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        gradient: LinearGradient(
          begin: Alignment.centerLeft,
          end: Alignment.centerRight,
          colors: [
            Colors.green[50]!,
            Colors.green[100]!.withOpacity(0.3),
          ],
        ),
      ),
      child: ListTile(
        leading: Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: Colors.green[100],
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(
            _getRecommendationIcon(r['icon'] ?? ''),
            color: Colors.green[800],
          ),
        ),
        title: Text(
          r['title'] ?? '',
          style: const TextStyle(fontWeight: FontWeight.w600),
        ),
        subtitle: Text(
          r['description'] ?? '',
          style: TextStyle(color: Colors.grey[700]),
        ),
        trailing: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          decoration: BoxDecoration(
            color: Colors.green[800],
            borderRadius: BorderRadius.circular(20),
          ),
          child: Text(
            'AQI ${r['minAqi'] ?? 100}+',
            style: const TextStyle(
              color: Colors.white,
              fontSize: 11,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
      ),
    ),
  );

  Widget _buildDosDontsCard(Map<String, dynamic> dd) => Card(
    elevation: 2,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(16),
    ),
    child: Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        gradient: LinearGradient(
          begin: Alignment.centerLeft,
          end: Alignment.centerRight,
          colors: dd['type'] == 'do' 
              ? [Colors.blue[50]!, Colors.blue[100]!.withOpacity(0.3)]
              : [Colors.red[50]!, Colors.red[100]!.withOpacity(0.3)],
        ),
      ),
      child: ListTile(
        leading: Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: dd['type'] == 'do' ? Colors.blue[100] : Colors.red[100],
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(
            _getDosDontsIcon(dd['icon'] ?? ''),
            color: dd['type'] == 'do' ? Colors.blue[800] : Colors.red[800],
          ),
        ),
        title: Text(
          dd['text'] ?? '',
          style: TextStyle(
            fontWeight: FontWeight.w500,
            color: Colors.grey[800],
          ),
        ),
        trailing: Chip(
          label: Text(
            dd['type'] == 'do' ? 'DO' : "DON'T",
            style: TextStyle(
              color: dd['type'] == 'do' ? Colors.blue[800] : Colors.red[800],
              fontSize: 11,
              fontWeight: FontWeight.bold,
            ),
          ),
          backgroundColor: dd['type'] == 'do' ? Colors.blue[50] : Colors.red[50],
          side: BorderSide.none,
        ),
      ),
    ),
  );

  Widget _buildNewsSection() => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      _buildSectionHeader('Air Quality News', 'Latest updates', Icons.article, Colors.orange),
      ...news.asMap().entries.map((entry) {
        final index = entry.key;
        final n = entry.value;
        return Card(
          elevation: 2,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          child: Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              gradient: LinearGradient(
                begin: Alignment.centerLeft,
                end: Alignment.centerRight,
                colors: [
                  Colors.orange[50]!,
                  Colors.orange[100]!.withOpacity(0.3),
                ],
              ),
            ),
            child: ListTile(
              leading: Container(
                width: 50,
                height: 50,
                decoration: BoxDecoration(
                  color: Colors.orange[100],
                  borderRadius: BorderRadius.circular(12),
                ),
                alignment: Alignment.center,
                child: Text(
                  '${index + 1}',
                  style: TextStyle(
                    color: Colors.orange[800],
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              title: Text(
                n['title'] ?? '',
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
              subtitle: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SizedBox(height: 4),
                  Text(
                    n['description'] ?? '',
                    style: TextStyle(color: Colors.grey[700]),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(
                          color: Colors.orange[100],
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          n['category']?.toString().toUpperCase() ?? 'UPDATE',
                          style: TextStyle(
                            color: Colors.orange[800],
                            fontSize: 10,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        '• ${n['source'] ?? 'News'}',
                        style: TextStyle(
                          fontSize: 12,
                          color: Colors.grey[600],
                        ),
                      ),
                      const Spacer(),
                      Text(
                        n['date'] is Timestamp 
                            ? DateFormat('MMM dd').format((n['date'] as Timestamp).toDate())
                            : 'Today',
                        style: TextStyle(
                          fontSize: 12,
                          color: Colors.grey[600],
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        );
      }).toList(),
    ],
  );

  // Helper methods
  Color _getSeverityColor(String severity) {
    switch (severity) {
      case 'good': return Colors.green;
      case 'moderate': return Colors.orange;
      case 'poor': return Colors.red;
      default: return Colors.green;
    }
  }

  IconData _getTrendIcon(String trend) {
    switch (trend) {
      case 'up': return Icons.arrow_upward;
      case 'down': return Icons.arrow_downward;
      default: return Icons.remove;
    }
  }

  Color _getTrendColor(String trend) {
    switch (trend) {
      case 'up': return Colors.red;
      case 'down': return Colors.green;
      default: return Colors.grey;
    }
  }

  String _getTrendText(String trend) {
    switch (trend) {
      case 'up': return 'Rising';
      case 'down': return 'Falling';
      default: return 'Stable';
    }
  }

  IconData _getPollutantIcon(String icon) {
    final map = {
      'particulate': Icons.grain,
      'dust': Icons.brightness_6,
      'co': Icons.cloud,
      'no2': Icons.factory,
      'humidity': Icons.water_drop,
      'wind': Icons.air,
    };
    return map[icon] ?? Icons.bar_chart;
  }

  IconData _getRecommendationIcon(String icon) {
    final map = {
      'outdoor': Icons.directions_walk,
      'purifier': Icons.air,
      'window': Icons.home,
      'water': Icons.local_drink,
    };
    return map[icon] ?? Icons.lightbulb;
  }

  IconData _getDosDontsIcon(String icon) {
    final map = {
      'mask': Icons.masks,
      'home': Icons.home,
      'purifier': Icons.air,
      'walk': Icons.directions_walk,
      'fire': Icons.fireplace,
      'exercise': Icons.fitness_center,
    };
    return map[icon] ?? Icons.check_circle;
  }

  double _getPollutantProgress(dynamic value, String label) {
    double val = double.tryParse(value.toString()) ?? 0.0;
    
    Map<String, double> maxValues = {
      'PM2.5': 150,
      'PM10': 200,
      'CO': 10,
      'NO2': 100,
      'Humidity': 100,
      'Wind Speed': 50,
    };
    
    double max = maxValues[label] ?? 100;
    return (val / max).clamp(0.0, 1.0);
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return Scaffold(
        backgroundColor: Colors.grey[50],
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              SpinKitFadingFour(
                color: Theme.of(context).primaryColor, 
                size: 50.0,
              ),
              const SizedBox(height: 20),
              Text(
                'Analyzing Air Quality...',
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  color: Colors.grey[600],
                ),
              ),
              const SizedBox(height: 10),
              LinearProgressIndicator(
                backgroundColor: Colors.grey[200],
                valueColor: AlwaysStoppedAnimation<Color>(
                  Theme.of(context).primaryColor,
                ),
                minHeight: 2,
              ),
            ],
          ),
        ),
      );
    }

    return Scaffold(
      backgroundColor: Colors.grey[50],
      appBar: AppBar(
        title: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.waves, color: Colors.blue[800], size: 28),
            const SizedBox(width: 10),
            Text(
              'AirSafe Monitor',
              style: TextStyle(
                fontWeight: FontWeight.w800,
                fontSize: 22,
                color: Colors.blue[900],
                letterSpacing: -0.5,
              ),
            ),
          ],
        ),
        centerTitle: true,
        elevation: 0,
        backgroundColor: Colors.white,
        foregroundColor: Colors.blue[800],
        shadowColor: Colors.blue[50]!.withOpacity(0.5),
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(
            bottom: Radius.circular(20),
          ),
        ),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Container(
            height: 1,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  Colors.blue[100]!,
                  Colors.blue[50]!,
                  Colors.blue[100]!,
                ],
              ),
            ),
          ),
        ),
      ),
      body: FadeTransition(
        opacity: _fadeAnimation,
        child: SafeArea(
          child: SingleChildScrollView(
            physics: const BouncingScrollPhysics(),
            child: Padding(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildHeader(),
                  const SizedBox(height: 24),
                  
                  // Health Insights Section
                  if (healthCards.isNotEmpty) ...[
                    _buildSectionHeader('Health Insights', 'Learn & Protect', Icons.insights, Colors.green),
                    const SizedBox(height: 12),
                    SizedBox(
                      height: 200, // Fixed height for horizontal scroll
                      child: ListView.separated(
                        scrollDirection: Axis.horizontal,
                        physics: const BouncingScrollPhysics(),
                        itemCount: healthCards.length,
                        separatorBuilder: (_, __) => const SizedBox(width: 12),
                        itemBuilder: (context, index) => SizedBox(
                          width: 200, // Fixed width for cards
                          child: HealthCardWidget(cardData: healthCards[index]),
                        ),
                      ),
                    ),
                    const SizedBox(height: 24),
                  ],
                  
                  // Pollutant Levels Section
                  if (aqiMetrics.isNotEmpty) ...[
                    _buildSectionHeader('Pollutant Levels', 'Current readings', Icons.poll, Colors.blue),
                    const SizedBox(height: 12),
                    GridView.builder(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: 2,
                        childAspectRatio: 1.1,
                        crossAxisSpacing: 12,
                        mainAxisSpacing: 12,
                      ),
                      itemCount: aqiMetrics.length,
                      itemBuilder: (context, index) {
                        var metric = aqiMetrics[index];
                        return _buildPollutantCard(metric, index);
                      },
                    ),
                    const SizedBox(height: 24),
                  ],
                  
                  // Recommendations Section
                  if (recommendations.isNotEmpty) ...[
                    _buildSectionHeader('Smart Suggestions', 'Personalized tips', Icons.lightbulb, Colors.amber),
                    const SizedBox(height: 12),
                    ...recommendations.map((r) => 
                      Padding(
                        padding: const EdgeInsets.only(bottom: 8.0),
                        child: _buildRecommendationCard(r),
                      )
                    ).toList(),
                    const SizedBox(height: 24),
                  ],
                  
                  // Safety Guide Section
                  if (dosDonts.isNotEmpty) ...[
                    _buildSectionHeader('Safety Guide', 'Do\'s & Don\'ts', Icons.safety_check, Colors.purple),
                    const SizedBox(height: 12),
                    GridView.builder(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: 1,
                        childAspectRatio: 3.5,
                        mainAxisSpacing: 8,
                      ),
                      itemCount: dosDonts.length,
                      itemBuilder: (context, index) {
                        var dd = dosDonts[index];
                        return _buildDosDontsCard(dd);
                      },
                    ),
                    const SizedBox(height: 24),
                  ],
                  
                  // News Section
                  if (news.isNotEmpty) ...[
                    _buildNewsSection(),
                    const SizedBox(height: 16),
                  ],
                  
                  // Footer
                  Container(
                    margin: const EdgeInsets.only(top: 16),
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Colors.blue[50],
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.refresh, color: Colors.blue[800], size: 16),
                        const SizedBox(width: 8),
                        Text(
                          'Data updates every 15 minutes',
                          style: TextStyle(
                            color: Colors.blue[800],
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// ----------------- HEALTH CARD WIDGET -----------------
class HealthCardWidget extends StatefulWidget {
  final Map<String, dynamic> cardData;
  const HealthCardWidget({super.key, required this.cardData});

  @override
  State<HealthCardWidget> createState() => _HealthCardWidgetState();
}

class _HealthCardWidgetState extends State<HealthCardWidget>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _scaleAnimation;
  bool _isHovering = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 300),
    );
    _scaleAnimation = Tween<double>(begin: 1.0, end: 1.05).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _handleHover(bool hovering) {
    if (hovering) {
      _controller.forward();
    } else {
      _controller.reverse();
    }
  }

  Color _getCardColor() {
    try {
      if (widget.cardData.containsKey('color') && widget.cardData['color'] is String) {
        final colorStr = widget.cardData['color'] as String;
        String hex = colorStr.replaceFirst('#', '');
        if (hex.length == 6) hex = 'FF$hex';
        return Color(int.parse(hex, radix: 16));
      }
    } catch (e) {
      print('Error parsing color: $e');
    }
    return _getFallbackColor();
  }

  Color _getFallbackColor() {
    final icon = widget.cardData['icon'] ?? 'air';
    final colorMap = {
      'air': const Color(0xFF4CAF50),
      'favorite': const Color(0xFFFF5252),
      'cloud': const Color(0xFF2196F3),
      'masks': const Color(0xFFFF9800),
      'update': const Color(0xFF9C27B0),
    };
    return colorMap[icon] ?? const Color(0xFF2196F3);
  }

  Color _getTextColor(Color backgroundColor) {
    final luminance = backgroundColor.computeLuminance();
    return luminance > 0.5 ? Colors.black87 : Colors.white;
  }

  @override
  Widget build(BuildContext context) {
    final cardColor = _getCardColor();
    final textColor = _getTextColor(cardColor);
    
    return MouseRegion(
      onEnter: (_) => _handleHover(true),
      onExit: (_) => _handleHover(false),
      child: GestureDetector(
        onTap: () {
          _controller.forward().then((_) => _controller.reverse());
        },
        child: AnimatedBuilder(
          animation: _controller,
          builder: (context, child) {
            return Transform.scale(
              scale: _scaleAnimation.value,
              child: Container(
                width: 200.0,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      cardColor.withOpacity(0.9),
                      cardColor.withOpacity(0.7),
                      cardColor.withOpacity(0.9),
                    ],
                  ),
                  borderRadius: BorderRadius.circular(24.0),
                  boxShadow: [
                    BoxShadow(
                      color: cardColor.withOpacity(0.3),
                      blurRadius: _isHovering ? 25.0 : 15.0,
                      spreadRadius: _isHovering ? 2.0 : 1.0,
                      offset: Offset(0, _isHovering ? 10.0 : 5.0),
                    ),
                  ],
                ),
                child: Padding(
                  padding: const EdgeInsets.all(20.0),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: textColor.withOpacity(0.1),
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: Icon(
                          _getIcon(widget.cardData['icon']),
                          size: 32,
                          color: textColor,
                        ),
                      ),
                      const SizedBox(height: 16),
                      Text(
                        widget.cardData['title']?.toString() ?? 'Title',
                        style: TextStyle(
                          color: textColor,
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                          height: 1.2,
                        ),
                        textAlign: TextAlign.center,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 6),
                      Text(
                        widget.cardData['subtitle']?.toString() ?? '',
                        style: TextStyle(
                          color: textColor.withOpacity(0.8),
                          fontSize: 12,
                          height: 1.3,
                        ),
                        textAlign: TextAlign.center,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                      if (widget.cardData['value'] != null)
                        Container(
                          margin: const EdgeInsets.only(top: 12),
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                          decoration: BoxDecoration(
                            color: textColor.withOpacity(0.1),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(
                            '${widget.cardData['value']} ${widget.cardData['unit'] ?? ''}',
                            style: TextStyle(
                              color: textColor,
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  IconData _getIcon(String? iconName) {
    final iconMap = {
      'air': Icons.air,
      'favorite': Icons.favorite,
      'cloud': Icons.cloud,
      'masks': Icons.masks,
      'update': Icons.update,
    };
    return iconMap[iconName] ?? Icons.air;
  }
}