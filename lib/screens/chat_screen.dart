import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import '../app_theme.dart';

class ChatScreen extends StatefulWidget {
  final String chatId;
  final String orderId;
  final String farmerId;
  final String customerId;
  final String peerId;
  final String peerName;

  const ChatScreen({
    super.key,
    required this.chatId,
    required this.orderId,
    required this.farmerId,
    required this.customerId,
    required this.peerId,
    required this.peerName,
  });

  static String buildChatId(
      String orderId, String farmerId, String customerId) {
    return '${orderId}_${farmerId}_$customerId';
  }

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final TextEditingController _messageController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  bool _isSending = false;

  String get _currentUserId => FirebaseAuth.instance.currentUser?.uid ?? '';

  String get _chatId => widget.chatId;

  String get _receiverId {
    if (_currentUserId == widget.farmerId) {
      return widget.customerId;
    }
    return widget.farmerId;
  }

  @override
  void initState() {
    super.initState();
    _prepareChat();
  }

  Future<void> _prepareChat() async {
    if (_currentUserId.isEmpty) return;

    try {
      final chatRef =
          FirebaseFirestore.instance.collection('chats').doc(_chatId);
      final snapshot = await chatRef.get();
      if (!snapshot.exists) {
        await chatRef.set({
          'participants': [widget.farmerId, widget.customerId],
          'orderId': widget.orderId,
          'createdAt': FieldValue.serverTimestamp(),
        });
      }
    } catch (_) {
      // Ignore initialization error; messages will still send later.
    }
  }

  Future<void> _sendMessage() async {
    final text = _messageController.text.trim();
    if (text.isEmpty) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
              content: Text('Please type a message before sending.')),
        );
      }
      return;
    }

    if (_currentUserId.isEmpty) return;

    setState(() {
      _isSending = true;
    });

    try {
      final chatRef =
          FirebaseFirestore.instance.collection('chats').doc(_chatId);
      final messageRef = chatRef.collection('messages').doc();
      final now = FieldValue.serverTimestamp();

      final batch = FirebaseFirestore.instance.batch();
      batch.set(
        chatRef,
        {
          'participants': [widget.farmerId, widget.customerId],
          'orderId': widget.orderId,
          'lastMessage': text,
          'lastMessageTime': now,
        },
        SetOptions(merge: true),
      );
      batch.set(
        messageRef,
        {
          'senderId': _currentUserId,
          'receiverId': _receiverId,
          'text': text,
          'timestamp': now,
          'isSeen': false,
        },
      );

      await batch.commit();
      _messageController.clear();
      await Future.delayed(const Duration(milliseconds: 50));
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 200),
          curve: Curves.easeOut,
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('Send failed: $e')));
      }
    } finally {
      if (mounted) {
        setState(() {
          _isSending = false;
        });
      }
    }
  }

  Widget _buildMessageBubble(Map<String, dynamic> data, bool isMe) {
    final bubbleColor = isMe ? AppTheme.primary : AppTheme.surface;
    final textColor = isMe ? Colors.white : AppTheme.textDark;
    final alignment = isMe ? CrossAxisAlignment.end : CrossAxisAlignment.start;
    final radius = BorderRadius.only(
      topLeft: const Radius.circular(16),
      topRight: const Radius.circular(16),
      bottomLeft: Radius.circular(isMe ? 16 : 4),
      bottomRight: Radius.circular(isMe ? 4 : 16),
    );

    return Column(
      crossAxisAlignment: alignment,
      children: [
        Container(
          margin: const EdgeInsets.symmetric(vertical: 6, horizontal: 16),
          padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 14),
          decoration: BoxDecoration(color: bubbleColor, borderRadius: radius),
          child: Text(
            data['text'] ?? '',
            style: TextStyle(
                color: textColor, fontSize: 14, fontFamily: 'Poppins'),
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.background,
      appBar: AppBar(
        title: Text(widget.peerName),
      ),
      body: Column(
        children: [
          Expanded(
            child: StreamBuilder<QuerySnapshot>(
              stream: FirebaseFirestore.instance
                  .collection('chats')
                  .doc(_chatId)
                  .collection('messages')
                  .orderBy('timestamp')
                  .snapshots(),
              builder: (context, snapshot) {
                if (snapshot.hasError) {
                  return Center(child: Text('Chat error: ${snapshot.error}'));
                }

                if (!snapshot.hasData) {
                  return const Center(
                      child:
                          CircularProgressIndicator(color: AppTheme.primary));
                }

                final docs = snapshot.data!.docs;
                if (docs.isEmpty) {
                  return const Center(
                    child: Padding(
                      padding: EdgeInsets.symmetric(horizontal: 24.0),
                      child: Text(
                        'No messages yet. Send the first message to start the conversation.',
                        textAlign: TextAlign.center,
                        style: TextStyle(fontSize: 14),
                      ),
                    ),
                  );
                }

                WidgetsBinding.instance.addPostFrameCallback((_) {
                  if (_scrollController.hasClients) {
                    _scrollController
                        .jumpTo(_scrollController.position.maxScrollExtent);
                  }
                });

                return ListView.builder(
                  controller: _scrollController,
                  padding: const EdgeInsets.only(top: 16, bottom: 16),
                  itemCount: docs.length,
                  itemBuilder: (context, index) {
                    final data = docs[index].data() as Map<String, dynamic>;
                    final isMe = data['senderId'] == _currentUserId;
                    return _buildMessageBubble(data, isMe);
                  },
                );
              },
            ),
          ),
          const Divider(height: 1),
          SafeArea(
            child: Container(
              color: AppTheme.surface,
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _messageController,
                      textInputAction: TextInputAction.send,
                      onSubmitted: (_) => _sendMessage(),
                      decoration: InputDecoration(
                        hintText: 'Type a message...',
                        contentPadding: const EdgeInsets.symmetric(
                            horizontal: 16, vertical: 14),
                        filled: true,
                        fillColor: AppTheme.background,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(30),
                          borderSide: BorderSide.none,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  CircleAvatar(
                    radius: 24,
                    backgroundColor: AppTheme.primary,
                    child: IconButton(
                      icon: _isSending
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                valueColor:
                                    AlwaysStoppedAnimation(Colors.white),
                              ),
                            )
                          : const Icon(Icons.send, color: Colors.white),
                      onPressed: _isSending ? null : _sendMessage,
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
