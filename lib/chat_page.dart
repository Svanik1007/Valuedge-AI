import 'package:flutter/material.dart';

import 'services/api_service.dart';

import 'services/chat_service.dart';

import 'package:cloud_functions/cloud_functions.dart';

class ChatPage extends StatefulWidget {
  final String username;

  const ChatPage({super.key, this.username = "User"});

  @override
  State<ChatPage> createState() => _ChatPageState();
}

class _ChatPageState extends State<ChatPage> {
  final messageController = TextEditingController();
  final ScrollController scrollController = ScrollController();
  List<Map<String, String>> messages = [];
  final ChatService chatService = ChatService();
  String? chatId;

  @override
  void initState() {
    super.initState();
    startNewChat();
  }

  Future<void> startNewChat() async {
    try {
      // Create a new conversation in Firestore
      final id = await chatService.createChat();

      if (!mounted) return;

      setState(() {
        chatId = id;
      });
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text("Could not create chat: $e")));
    }
  }

  Future<void> sendMessage() async {
    String message = messageController.text.trim();

    if (message.isEmpty) {
      return;
    }

    if (chatId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Chat is still loading. Please wait.")),
      );
      return;
    }

    setState(() {
      messages.add({"text": message, "sender": "user"});
    });

    messageController.clear();

    // Save the user's message in Firestore
    await chatService.saveMessage(chatId!, message, "user");

    // Get the AI's response
    final callable = FirebaseFunctions.instance.httpsCallable('chatWithGroq');

    final result = await callable.call({'message': message});

    String reply =
        result.data['reply'] as String; // Save the AI's response in Firestore
    await chatService.saveMessage(chatId!, reply, "ai");

    if (!mounted) return;

    WidgetsBinding.instance.addPostFrameCallback((_) {
      scrollController.animateTo(
        scrollController.position.maxScrollExtent,
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeOut,
      );
    });

    setState(() {
      messages.add({"text": reply, "sender": "ai"});
    });

    WidgetsBinding.instance.addPostFrameCallback((_) {
      scrollController.animateTo(
        scrollController.position.maxScrollExtent,
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeOut,
      );
    });
  }

  @override
  void dispose() {
    messageController.dispose();
    scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Row(
          children: [
            Icon(Icons.smart_toy),
            SizedBox(width: 10),
            Text("ValuEdge AI"),
          ],
        ),
        backgroundColor: Colors.deepPurple,
        foregroundColor: Colors.white,
      ),
      body: Column(
        children: [
          Padding(
            padding: EdgeInsets.all(20),
            child: Text(
              "Hey ${widget.username}! 👋\nI'm your AI assistant. Ask me anything!",
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w500,
                color: Colors.black87,
              ),
            ),
          ),
          Expanded(
            child: ListView.builder(
              controller: scrollController,
              physics: const ClampingScrollPhysics(),
              itemCount: messages.length,
              itemBuilder: (context, index) {
                return Align(
                  alignment: messages[index]["sender"] == "user"
                      ? Alignment.centerRight
                      : Alignment.centerLeft,
                  child: Container(
                    margin: const EdgeInsets.symmetric(
                      horizontal: 15,
                      vertical: 8,
                    ),
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: messages[index]["sender"] == "user"
                          ? Colors.deepPurple.shade100
                          : Colors.grey.shade300,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      messages[index]["text"]!,
                      style: const TextStyle(fontSize: 16),
                    ),
                  ),
                );
              },
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(15),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: messageController,
                    decoration: InputDecoration(
                      hintText: "Ask me anything...",
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(25),
                      ),
                    ),
                  ),
                ),

                const SizedBox(width: 10),
                IconButton(
                  onPressed: sendMessage,
                  icon: const Icon(Icons.send),
                  color: Colors.deepPurple,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
