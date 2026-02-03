// chatbot_screen.dart
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';

class ChatbotScreen extends StatefulWidget {
  const ChatbotScreen({Key? key}) : super(key: key);

  @override
  State<ChatbotScreen> createState() => _ChatbotScreenState();
}

class _ChatbotScreenState extends State<ChatbotScreen> with SingleTickerProviderStateMixin {
  final TextEditingController _messageController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;
  
  List<ChatMessage> _messages = [];
  bool _isTyping = false;
  bool _isBottomSheetOpen = false;
  late AnimationController _animationController;
  late Animation<double> _scaleAnimation;
  
  @override
  void initState() {
    super.initState();
    
    // Initialize animations
    _animationController = AnimationController(
      duration: const Duration(milliseconds: 300),
      vsync: this,
    );
    
    _scaleAnimation = Tween<double>(begin: 0.95, end: 1.0).animate(
      CurvedAnimation(
        parent: _animationController,
        curve: Curves.easeOut,
      ),
    );
    
    // Load initial messages
    _loadInitialMessages();
    
    // Auto scroll to bottom when new messages arrive
    _scrollController.addListener(() {
      if (_scrollController.position.maxScrollExtent - _scrollController.position.pixels < 100) {
        _scrollToBottom();
      }
    });
  }
  
  @override
  void dispose() {
    _messageController.dispose();
    _scrollController.dispose();
    _animationController.dispose();
    super.dispose();
  }
  
  void _loadInitialMessages() {
    setState(() {
      _messages = [
        ChatMessage(
          text: "Hi! I'm your Air Quality Assistant. How can I help you today?",
          isUser: false,
          timestamp: DateTime.now(),
          avatar: '🤖',
        ),
        ChatMessage(
          text: "You can ask me about:\n• Current AQI levels\n• Health precautions\n• Pollution forecasts\n• Air quality tips",
          isUser: false,
          timestamp: DateTime.now(),
          avatar: '🤖',
        ),
      ];
    });
    
    // Scroll to bottom after initial messages
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _scrollToBottom();
    });
  }
  
  void _scrollToBottom() {
    if (_scrollController.hasClients) {
      _scrollController.animateTo(
        _scrollController.position.maxScrollExtent,
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeOut,
      );
    }
  }
  
  Future<void> _sendMessage() async {
    final message = _messageController.text.trim();
    if (message.isEmpty) return;
    
    // Add user message
    final userMessage = ChatMessage(
      text: message,
      isUser: true,
      timestamp: DateTime.now(),
      avatar: _auth.currentUser?.displayName?[0] ?? '👤',
    );
    
    setState(() {
      _messages.add(userMessage);
      _isTyping = true;
    });
    
    _messageController.clear();
    _scrollToBottom();
    
    // Get AI response (simulate with a delay)
    await Future.delayed(const Duration(milliseconds: 500));
    
    final aiResponse = await _getAIResponse(message);
    
    setState(() {
      _isTyping = false;
      _messages.add(ChatMessage(
        text: aiResponse,
        isUser: false,
        timestamp: DateTime.now(),
        avatar: '🤖',
      ));
    });
    
    _scrollToBottom();
    
    // Save to Firestore if user is logged in
    await _saveMessageToFirestore(message, aiResponse);
  }
  
  Future<String> _getAIResponse(String userMessage) async {
    // Simulate AI responses based on keywords
    final lowerMessage = userMessage.toLowerCase();
    
    if (lowerMessage.contains('aqi') || lowerMessage.contains('quality')) {
      return "The current AQI in your area is 163 (Unhealthy). I recommend:\n• Stay indoors with windows closed\n• Use air purifiers\n• Wear N95 masks if going outside\n• Limit physical activities";
    } else if (lowerMessage.contains('health') || lowerMessage.contains('sick')) {
      return "For health concerns with poor air quality:\n• People with asthma should use inhalers\n• Elderly and children should stay indoors\n• Drink plenty of water\n• Use air purifiers with HEPA filters\n• Monitor symptoms and seek medical help if breathing difficulties worsen";
    } else if (lowerMessage.contains('mask') || lowerMessage.contains('n95')) {
      return "For air pollution, use N95 or KN95 masks. Surgical masks are less effective. Ensure proper fit:\n• Cover nose and mouth completely\n• No gaps on the sides\n• Replace when damp or after 8 hours of use\n• Wash hands before and after handling";
    } else if (lowerMessage.contains('purifier') || lowerMessage.contains('filter')) {
      return "For air purifiers:\n• Choose HEPA filters for PM2.5\n• CADR rating should match room size\n• Run continuously in polluted areas\n• Replace filters every 6-12 months\n• Place in frequently used rooms\n• Keep doors/windows closed for best results";
    } else if (lowerMessage.contains('forecast') || lowerMessage.contains('tomorrow')) {
      return "Air quality forecast for tomorrow:\n• Expected AQI: 158 (Unhealthy)\n• Primary pollutant: PM2.5\n• Winds: 12-15 km/h from NW\n• Best time to go out: 10 AM - 2 PM\n• Precautions: Limit outdoor activities";
    } else if (lowerMessage.contains('plant') || lowerMessage.contains('indoor')) {
      return "Top air-purifying plants:\n1. Snake Plant - removes benzene, formaldehyde\n2. Peace Lily - removes ammonia, benzene\n3. Spider Plant - removes carbon monoxide\n4. Aloe Vera - removes formaldehyde\n5. English Ivy - reduces mold\nNote: Plants have limited effect on PM2.5";
    } else if (lowerMessage.contains('ventilation') || lowerMessage.contains('window')) {
      return "Ventilation tips:\n• Open windows when outdoor AQI < 50\n• Use exhaust fans in kitchen/bathroom\n• Create cross-ventilation when air is clean\n• Avoid opening windows during rush hours\n• Consider air-to-air heat exchangers for constant fresh air";
    } else if (lowerMessage.contains('exercise') || lowerMessage.contains('workout')) {
      return "Exercise guidelines by AQI:\n• AQI 0-50: All outdoor activities safe\n• AQI 51-100: Sensitive groups reduce intense activities\n• AQI 101-150: Everyone reduce prolonged exertion\n• AQI 151+: Move indoors, use gym or home workout\n• Always listen to your body and reduce intensity if coughing";
    } else if (lowerMessage.contains('car') || lowerMessage.contains('travel')) {
      return "Travel tips during poor air quality:\n• Use car's recirculation mode\n• Keep windows closed\n• Maintain car AC filters\n• Avoid rush hour traffic\n• Consider public transport with AC\n• Plan routes away from heavy traffic areas";
    } else if (lowerMessage.contains('children') || lowerMessage.contains('baby')) {
      return "Protecting children from air pollution:\n• Limit outdoor play when AQI > 100\n• Use stroller covers in polluted areas\n• Create clean room at home\n• Use child-sized N95 masks if needed\n• Monitor for cough, wheezing, or eye irritation\n• Keep indoor humidity 40-60% to reduce irritants";
    } else {
      return "I understand you're asking about air quality. Could you be more specific? I can help with:\n• Current pollution levels\n• Health protection tips\n• Air purifier recommendations\n• Mask guidance\n• Indoor air quality improvements\n• Travel advice during pollution";
    }
  }
  
  Future<void> _saveMessageToFirestore(String userMessage, String aiResponse) async {
    try {
      final user = _auth.currentUser;
      if (user != null) {
        await _firestore.collection('chat_history').add({
          'userId': user.uid,
          'userMessage': userMessage,
          'aiResponse': aiResponse,
          'timestamp': DateTime.now(),
        });
      }
    } catch (e) {
      print('Error saving chat: $e');
    }
  }
  
  void _toggleBottomSheet() {
    setState(() {
      _isBottomSheetOpen = !_isBottomSheetOpen;
    });
    
    if (_isBottomSheetOpen) {
      _animationController.forward();
    } else {
      _animationController.reverse();
    }
  }
  
  Widget _buildQuickReplies() {
    final quickReplies = [
      'Current AQI?',
      'Health tips?',
      'Best masks?',
      'Air purifier help',
      'Tomorrow\'s forecast',
      'Exercise advice',
    ];
    
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: quickReplies.map((reply) {
        return ActionChip(
          label: Text(reply),
          backgroundColor: Colors.blue[50],
          labelStyle: TextStyle(color: Colors.blue[700], fontSize: 13),
          onPressed: () {
            _messageController.text = reply;
            _sendMessage();
          },
        );
      }).toList(),
    );
  }
  
 @override
Widget build(BuildContext context) {
  final mediaQuery = MediaQuery.of(context);
  final paddingBottom = mediaQuery.padding.bottom;
  final viewInsetsBottom = mediaQuery.viewInsets.bottom;
  
  return Scaffold(
    backgroundColor: Colors.transparent,
    body: GestureDetector(
      onTap: () => FocusScope.of(context).unfocus(),
      child: Stack(
        children: [
          // Background overlay
          if (_isBottomSheetOpen)
            Container(
              color: Colors.black54,
            ),
          
          // Chat bottom sheet
          Positioned(
            bottom: 0,
            left: 0,
            right: 0,
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 300),
              height: _isBottomSheetOpen 
                  ? MediaQuery.of(context).size.height * 0.85 - paddingBottom
                  : 70,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.only(
                  topLeft: Radius.circular(_isBottomSheetOpen ? 24 : 0),
                  topRight: Radius.circular(_isBottomSheetOpen ? 24 : 0),
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.2),
                    blurRadius: 20,
                    spreadRadius: 2,
                  ),
                ],
              ),
              child: _isBottomSheetOpen
                  ? _buildExpandedChat()
                  : _buildCollapsedChat(),
            ),
          ),
        ],
      ),
    ),
  );
}
  
  Widget _buildCollapsedChat() {
    return GestureDetector(
      onTap: _toggleBottomSheet,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
        child: Row(
          children: [
            Container(
              width: 46,
              height: 46,
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFF4CAF50), Color(0xFF2E7D32)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: Colors.green.withOpacity(0.3),
                    blurRadius: 10,
                    spreadRadius: 2,
                  ),
                ],
              ),
              child: const Center(
                child: Icon(
                  Icons.chat_bubble_outline,
                  color: Colors.white,
                  size: 22,
                ),
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    'Air Quality Assistant',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                      color: Colors.grey[800],
                    ),
                  ),
                  Text(
                    'Tap to chat about air quality',
                    style: TextStyle(
                      fontSize: 12,
                      color: Colors.grey[600],
                    ),
                  ),
                ],
              ),
            ),
            const Icon(
              Icons.keyboard_arrow_up,
              color: Colors.grey,
              size: 24,
            ),
          ],
        ),
      ),
    );
  }
  
  Widget _buildExpandedChat() {
    return SafeArea(
      top:false, 
      bottom:true ,
      child: Column(
      children: [
        // Header
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: const BorderRadius.only(
              topLeft: Radius.circular(24),
              topRight: Radius.circular(24),
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.grey.withOpacity(0.1),
                blurRadius: 5,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Row(
            children: [
              GestureDetector(
                onTap: _toggleBottomSheet,
                child: Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: Colors.grey[100],
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.keyboard_arrow_down,
                    color: Colors.grey,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Container(
                width: 50,
                height: 50,
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFF4CAF50), Color(0xFF2E7D32)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                      color: Colors.green.withOpacity(0.3),
                      blurRadius: 10,
                    ),
                  ],
                ),
                child: const Center(
                  child: Icon(
                    Icons.chat_bubble_outline,
                    color: Colors.white,
                    size: 24,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Air Quality Assistant',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                        color: Colors.grey[800],
                      ),
                    ),
                    Text(
                      'Always here to help with air quality questions',
                      style: TextStyle(
                        fontSize: 12,
                        color: Colors.grey[600],
                      ),
                    ),
                  ],
                ),
              ),
              IconButton(
                onPressed: () {
                  // Clear chat
                  showDialog(
                    context: context,
                    builder: (context) => AlertDialog(
                      title: const Text('Clear Chat'),
                      content: const Text('Are you sure you want to clear all messages?'),
                      actions: [
                        TextButton(
                          onPressed: () => Navigator.pop(context),
                          child: const Text('Cancel'),
                        ),
                        TextButton(
                          onPressed: () {
                            setState(() {
                              _messages.clear();
                            });
                            _loadInitialMessages();
                            Navigator.pop(context);
                          },
                          child: const Text('Clear', style: TextStyle(color: Colors.red)),
                        ),
                      ],
                    ),
                  );
                },
                icon: Icon(Icons.delete_outline, color: Colors.grey[600]),
              ),
            ],
          ),
        ),
        
        // Quick replies
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          color: Colors.grey[50],
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Quick questions:',
                style: TextStyle(
                  fontSize: 12,
                  color: Colors.grey[600],
                  fontWeight: FontWeight.w500,
                ),
              ),
              const SizedBox(height: 8),
              _buildQuickReplies(),
            ],
          ),
        ),
        
        // Messages
        Expanded(
          child: Container(
            color: Colors.grey[50],
            child: ListView.builder(
              controller: _scrollController,
              padding: const EdgeInsets.all(16),
              itemCount: _messages.length + (_isTyping ? 1 : 0),
              itemBuilder: (context, index) {
                if (index < _messages.length) {
                  return _buildMessageBubble(_messages[index]);
                } else {
                  return _buildTypingIndicator();
                }
              },
            ),
          ),
        ),
        
        // Input area
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.white,
            border: Border(top: BorderSide(color: Colors.grey[200]!)),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.05),
                blurRadius: 10,
                offset: const Offset(0, -2),
              ),
            ],
          ),
          child: Row(
            children: [
              Expanded(
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  decoration: BoxDecoration(
                    color: Colors.grey[100],
                    borderRadius: BorderRadius.circular(25),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _messageController,
                          decoration: const InputDecoration(
                            hintText: 'Type your air quality question...',
                            border: InputBorder.none,
                            hintStyle: TextStyle(color: Colors.grey),
                          ),
                          style: const TextStyle(fontSize: 14),
                          maxLines: null,
                          onSubmitted: (_) => _sendMessage(),
                        ),
                      ),
                      IconButton(
                        onPressed: () {
                          // Voice input
                        },
                        icon: Icon(Icons.mic, color: Colors.grey[600], size: 20),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFF4CAF50), Color(0xFF2E7D32)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                      color: Colors.green.withOpacity(0.3),
                      blurRadius: 8,
                    ),
                  ],
                ),
                child: IconButton(
                  onPressed: _sendMessage,
                  icon: const Icon(Icons.send, color: Colors.white, size: 20),
                ),
              ),
            ],
          ),
        ),
      ],
      ),
    );
  }
  
  Widget _buildMessageBubble(ChatMessage message) {
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: message.isUser ? MainAxisAlignment.end : MainAxisAlignment.start,
        children: [
          if (!message.isUser)
            Container(
              width: 32,
              height: 32,
              margin: const EdgeInsets.only(right: 8, top: 4),
              decoration: BoxDecoration(
                color: const Color(0xFF4CAF50),
                shape: BoxShape.circle,
              ),
              child: Center(
                child: Text(
                  message.avatar,
                  style: const TextStyle(fontSize: 16),
                ),
              ),
            ),
          
          Flexible(
            child: Column(
              crossAxisAlignment: message.isUser ? CrossAxisAlignment.end : CrossAxisAlignment.start,
              children: [
                Container(
                  padding: const EdgeInsets.all(14),
                  constraints: BoxConstraints(
                    maxWidth: MediaQuery.of(context).size.width * 0.75,
                  ),
                  decoration: BoxDecoration(
                    color: message.isUser
                        ? const Color(0xFF4CAF50)
                        : Colors.white,
                    borderRadius: BorderRadius.only(
                      topLeft: const Radius.circular(20),
                      topRight: const Radius.circular(20),
                      bottomLeft: Radius.circular(message.isUser ? 20 : 4),
                      bottomRight: Radius.circular(message.isUser ? 4 : 20),
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.05),
                        blurRadius: 5,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  child: Text(
                    message.text,
                    style: TextStyle(
                      color: message.isUser ? Colors.white : Colors.grey[800],
                      fontSize: 14,
                      height: 1.4,
                    ),
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  DateFormat('h:mm a').format(message.timestamp),
                  style: TextStyle(
                    fontSize: 10,
                    color: Colors.grey[500],
                  ),
                ),
              ],
            ),
          ),
          
          if (message.isUser)
            Container(
              width: 32,
              height: 32,
              margin: const EdgeInsets.only(left: 8, top: 4),
              decoration: BoxDecoration(
                color: Colors.blue,
                shape: BoxShape.circle,
              ),
              child: Center(
                child: Text(
                  message.avatar,
                  style: const TextStyle(fontSize: 14, color: Colors.white),
                ),
              ),
            ),
        ],
      ),
    );
  }
  
  Widget _buildTypingIndicator() {
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 32,
            height: 32,
            margin: const EdgeInsets.only(right: 8, top: 4),
            decoration: const BoxDecoration(
              color: Color(0xFF4CAF50),
              shape: BoxShape.circle,
            ),
            child: const Center(
              child: Text(
                '🤖',
                style: TextStyle(fontSize: 16),
              ),
            ),
          ),
          Flexible(
            child: Container(
              padding: const EdgeInsets.all(14),
              constraints: BoxConstraints(
                maxWidth: MediaQuery.of(context).size.width * 0.75,
              ),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: const BorderRadius.only(
                  topLeft: Radius.circular(4),
                  topRight: Radius.circular(20),
                  bottomLeft: Radius.circular(20),
                  bottomRight: Radius.circular(20),
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.05),
                    blurRadius: 5,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 8,
                    height: 8,
                    margin: const EdgeInsets.only(right: 4),
                    decoration: BoxDecoration(
                      color: Colors.grey[400],
                      shape: BoxShape.circle,
                    ),
                  ),
                  Container(
                    width: 8,
                    height: 8,
                    margin: const EdgeInsets.only(right: 4),
                    decoration: BoxDecoration(
                      color: Colors.grey[400],
                      shape: BoxShape.circle,
                    ),
                  ),
                  Container(
                    width: 8,
                    height: 8,
                    decoration: BoxDecoration(
                      color: Colors.grey[400],
                      shape: BoxShape.circle,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class ChatMessage {
  final String text;
  final bool isUser;
  final DateTime timestamp;
  final String avatar;
  
  ChatMessage({
    required this.text,
    required this.isUser,
    required this.timestamp,
    required this.avatar,
  });
}