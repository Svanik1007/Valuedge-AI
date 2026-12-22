import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class ChatService {
  Future<String> createChat() async {
    // Get the currently logged-in user
    final user = FirebaseAuth.instance.currentUser;

    if (user == null) {
      throw Exception("User is not logged in");
    }

    // Create a new chat document in Firestore
    final chat = await FirebaseFirestore.instance
        .collection('users')
        .doc(user.uid)
        .collection('chats')
        .add({'createdAt': FieldValue.serverTimestamp(), 'title': 'New chat'});

    // Return the chat's unique ID
    return chat.id;
  }

  Future<void> saveMessage(String chatId, String message, String sender) async {
    final user = FirebaseAuth.instance.currentUser;

    if (user == null) {
      throw Exception("User is not logged in");
    }

    await FirebaseFirestore.instance
        .collection('users')
        .doc(user.uid)
        .collection('chats')
        .doc(chatId)
        .collection('messages')
        .add({
          'text': message,
          'sender': sender,
          'timestamp': FieldValue.serverTimestamp(),
        });
  }
}
