// lib/screens/customer/pabili_portal_screen.dart
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';  // Add this import
import 'package:image_picker/image_picker.dart';
import '../../theme/dark_theme.dart';

class PabiliPortalScreen extends StatefulWidget {
  const PabiliPortalScreen({super.key});

  @override
  State<PabiliPortalScreen> createState() => _PabiliPortalScreenState();
}

class _PabiliPortalScreenState extends State<PabiliPortalScreen> {
  final TextEditingController _messageController = TextEditingController();
  File? _attachedImage;
  final List<Map<String, dynamic>> _conversations = [];
  
  Future<void> _pickImage() async {
    final picker = ImagePicker();
    final picked = await picker.pickImage(source: ImageSource.gallery);
    if (picked != null) {
      setState(() {
        _attachedImage = File(picked.path);
      });
    }
  }
  
  void _sendRequest() {
    if (_messageController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter your request'), backgroundColor: DarkTheme.errorColor),
      );
      return;
    }
    
    setState(() {
      _conversations.insert(0, {
        'message': _messageController.text,
        'image': _attachedImage?.path,
        'timestamp': DateTime.now(),
        'isUser': true,
      });
      _messageController.clear();
      _attachedImage = null;
    });
    
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Request sent to store owner!'), backgroundColor: DarkTheme.successColor),
    );
  }
  
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Pabili Portal'),
        backgroundColor: DarkTheme.surfaceColor,
      ),
      body: Column(
        children: [
          // Info Banner
          Container(
            margin: const EdgeInsets.all(16),
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: DarkTheme.primaryColor.withOpacity(0.1),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: DarkTheme.primaryColor.withOpacity(0.3)),
            ),
            child: Row(
              children: [
                Icon(Icons.info_outline, color: DarkTheme.primaryColor),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    'Can\'t find what you need? Send us a pabili request and we\'ll help you find it!',
                    style: TextStyle(color: Colors.grey.shade300, fontSize: 12),
                  ),
                ),
              ],
            ),
          ),
          
          // Conversation List
          Expanded(
            child: _conversations.isEmpty
                ? Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.chat_bubble_outline, size: 64, color: Colors.grey.shade600),
                        const SizedBox(height: 16),
                        Text('No requests yet', style: TextStyle(color: Colors.grey.shade500)),
                        const SizedBox(height: 8),
                        Text('Send a message to the store owner', style: TextStyle(color: Colors.grey.shade600, fontSize: 12)),
                      ],
                    ),
                  )
                : ListView.builder(
                    padding: const EdgeInsets.all(16),
                    itemCount: _conversations.length,
                    itemBuilder: (context, index) {
                      final msg = _conversations[index];
                      return Align(
                        alignment: Alignment.centerRight,
                        child: Container(
                          margin: const EdgeInsets.only(bottom: 12),
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: DarkTheme.primaryColor.withOpacity(0.2),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              Text(msg['message'], style: const TextStyle(color: Colors.white)),
                              if (msg['image'] != null)
                                Padding(
                                  padding: const EdgeInsets.only(top: 8),
                                  child: Image.file(
                                    File(msg['image']),
                                    height: 100,
                                    width: 100,
                                    fit: BoxFit.cover,
                                  ),
                                ),
                              const SizedBox(height: 4),
                              Text(
                                DateFormat('HH:mm').format(msg['timestamp']),
                                style: TextStyle(color: Colors.grey.shade500, fontSize: 10),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
          ),
          
          // Input Area
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: DarkTheme.surfaceColor,
              border: Border(top: BorderSide(color: Colors.grey.shade800)),
            ),
            child: Row(
              children: [
                IconButton(
                  icon: Icon(_attachedImage != null ? Icons.image : Icons.attach_file, color: DarkTheme.primaryColor),
                  onPressed: _pickImage,
                ),
                Expanded(
                  child: TextField(
                    controller: _messageController,
                    decoration: InputDecoration(
                      hintText: 'Type your pabili request...',
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(24),
                        borderSide: BorderSide.none,
                      ),
                      filled: true,
                      fillColor: Colors.grey.shade800,
                      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                    ),
                    maxLines: 3,
                    minLines: 1,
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
                    onPressed: _sendRequest,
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