// lib/screens/customer/messages_screen.dart
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../database/database_helper.dart';
import '../../providers/auth_provider.dart';
import 'package:provider/provider.dart';
import '../../theme/dark_theme.dart';

class MessagesScreen extends StatefulWidget {
  const MessagesScreen({super.key});

  @override
  State<MessagesScreen> createState() => _MessagesScreenState();
}

class _MessagesScreenState extends State<MessagesScreen> {
  List<Map<String, dynamic>> _conversations = [];
  bool _isLoading = true;
  
  @override
  void initState() {
    super.initState();
    _loadConversations();
  }
  
  Future<void> _loadConversations() async {
    setState(() => _isLoading = true);
    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    final userId = authProvider.currentUser?['id'];
    if (userId != null) {
      // Get unique conversations from chat messages
      final db = await DatabaseHelper.instance.database;
      final messages = await db.query(
        'chat_messages',
        where: 'user_id = ?',
        whereArgs: [userId],
        orderBy: 'created_at DESC',
      );
      
      // Group by shop
      final Map<String, List<Map<String, dynamic>>> grouped = {};
      for (var msg in messages) {
        final shopId = msg['shop_id'] ?? 'owner';
        if (!grouped.containsKey(shopId)) {
          grouped[shopId] = [];
        }
        grouped[shopId]!.add(msg);
      }
      
      _conversations = grouped.entries.map((entry) => {
        'shop_id': entry.key,
        'shop_name': entry.key == 'owner' ? 'Store Owner' : entry.key,
        'last_message': entry.value.first['message'],
        'last_message_time': entry.value.first['created_at'],
        'unread_count': entry.value.where((m) => m['is_read'] == 0 && m['is_from_user'] == 0).length,
      }).toList();
    }
    setState(() => _isLoading = false);
  }
  
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: DarkTheme.backgroundColor,
      appBar: AppBar(
        title: const Text('Messages'),
        backgroundColor: DarkTheme.surfaceColor,
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _conversations.isEmpty
              ? Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.chat_bubble_outline, size: 64, color: DarkTheme.textSecondary),
                      const SizedBox(height: 16),
                      Text('No messages yet', style: TextStyle(color: DarkTheme.textSecondary)),
                    ],
                  ),
                )
              : ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: _conversations.length,
                  itemBuilder: (context, index) {
                    final conv = _conversations[index];
                    return Card(
                      margin: const EdgeInsets.only(bottom: 12),
                      child: ListTile(
                        leading: CircleAvatar(
                          backgroundColor: DarkTheme.primaryColor.withOpacity(0.2),
                          child: Text(conv['shop_name'][0].toUpperCase(), style: const TextStyle(color: Colors.white)),
                        ),
                        title: Text(conv['shop_name'], style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.white)),
                        subtitle: Text(conv['last_message'], maxLines: 1, style: TextStyle(color: DarkTheme.textSecondary)),
                        trailing: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(DateFormat('MMM dd').format(DateTime.parse(conv['last_message_time'])), style: const TextStyle(fontSize: 11, color: Colors.grey)),
                            if (conv['unread_count'] > 0)
                              Container(
                                margin: const EdgeInsets.only(top: 4),
                                padding: const EdgeInsets.all(4),
                                decoration: const BoxDecoration(color: Colors.red, shape: BoxShape.circle),
                                child: Text('${conv['unread_count']}', style: const TextStyle(color: Colors.white, fontSize: 10)),
                              ),
                          ],
                        ),
                        onTap: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => ChatDetailScreen(shopId: conv['shop_id'], shopName: conv['shop_name']),
                            ),
                          ).then((_) => _loadConversations());
                        },
                      ),
                    );
                  },
                ),
    );
  }
}

class ChatDetailScreen extends StatefulWidget {
  final String shopId;
  final String shopName;
  const ChatDetailScreen({super.key, required this.shopId, required this.shopName});

  @override
  State<ChatDetailScreen> createState() => _ChatDetailScreenState();
}

class _ChatDetailScreenState extends State<ChatDetailScreen> {
  final TextEditingController _messageController = TextEditingController();
  List<Map<String, dynamic>> _messages = [];
  bool _isLoading = true;
  
  @override
  void initState() {
    super.initState();
    _loadMessages();
  }
  
  Future<void> _loadMessages() async {
    setState(() => _isLoading = true);
    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    final userId = authProvider.currentUser?['id'];
    if (userId != null) {
      final db = await DatabaseHelper.instance.database;
      final messages = await db.query(
        'chat_messages',
        where: 'user_id = ? AND shop_id = ?',
        whereArgs: [userId, widget.shopId],
        orderBy: 'created_at ASC',
      );
      setState(() {
        _messages = messages;
        _isLoading = false;
      });
      
      // Mark as read
      await db.update(
        'chat_messages',
        {'is_read': 1},
        where: 'user_id = ? AND shop_id = ? AND is_from_user = ?',
        whereArgs: [userId, widget.shopId, 0],
      );
    }
  }
  
  Future<void> _sendMessage() async {
    if (_messageController.text.trim().isEmpty) return;
    
    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    final userId = authProvider.currentUser?['id'];
    
    if (userId != null) {
      final message = {
        'id': DateTime.now().millisecondsSinceEpoch.toString(),
        'user_id': userId,
        'shop_id': widget.shopId,
        'message': _messageController.text,
        'is_from_user': 1,
        'is_read': 0,
        'created_at': DateTime.now().toIso8601String(),
      };
      
      final db = await DatabaseHelper.instance.database;
      await db.insert('chat_messages', message);
      _messageController.clear();
      await _loadMessages();
    }
  }
  
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: DarkTheme.backgroundColor,
      appBar: AppBar(
        title: Text(widget.shopName),
        backgroundColor: DarkTheme.surfaceColor,
      ),
      body: Column(
        children: [
          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator())
                : _messages.isEmpty
                    ? Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.chat_bubble_outline, size: 64, color: DarkTheme.textSecondary),
                            const SizedBox(height: 16),
                            Text('No messages yet', style: TextStyle(color: DarkTheme.textSecondary)),
                            const SizedBox(height: 8),
                            Text('Send a message to ${widget.shopName}', style: TextStyle(color: DarkTheme.textSecondary)),
                          ],
                        ),
                      )
                    : ListView.builder(
                        padding: const EdgeInsets.all(16),
                        itemCount: _messages.length,
                        itemBuilder: (context, index) {
                          final msg = _messages[index];
                          final isFromUser = msg['is_from_user'] == 1;
                          return Align(
                            alignment: isFromUser ? Alignment.centerRight : Alignment.centerLeft,
                            child: Container(
                              margin: const EdgeInsets.only(bottom: 12),
                              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                              decoration: BoxDecoration(
                                color: isFromUser ? DarkTheme.primaryColor.withOpacity(0.2) : DarkTheme.surfaceColor,
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.end,
                                children: [
                                  Text(msg['message'], style: const TextStyle(color: Colors.white)),
                                  const SizedBox(height: 4),
                                  Text(
                                    DateFormat('HH:mm').format(DateTime.parse(msg['created_at'])),
                                    style: TextStyle(fontSize: 10, color: DarkTheme.textSecondary),
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
          ),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: DarkTheme.surfaceColor,
              border: Border(top: BorderSide(color: DarkTheme.cardBorder)),
            ),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _messageController,
                    decoration: InputDecoration(
                      hintText: 'Type a message...',
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(24),
                        borderSide: BorderSide.none,
                      ),
                      filled: true,
                      fillColor: DarkTheme.backgroundColor,
                      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  decoration: BoxDecoration(
                    color: DarkTheme.primaryColor,
                    shape: BoxShape.circle,
                  ),
                  child: IconButton(
                    icon: const Icon(Icons.send, color: Colors.black),
                    onPressed: _sendMessage,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}