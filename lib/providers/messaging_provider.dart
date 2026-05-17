import 'package:flutter/material.dart';
import '../models/chat_model.dart';
import '../models/message_model.dart';
import '../services/firebase_messaging_api.dart';

class MessagingProvider with ChangeNotifier {
  final FirebaseMessagingAPI _api = FirebaseMessagingAPI();

  // ── Chat list ──────────────────────────────────────────────────────

  /// Stream of all chats the current user participates in.
  Stream<List<ChatModel>> getChats(String uid) => _api.getChats(uid);

  /// Find or create a 1-on-1 chat with another user.
  Future<String> getOrCreateChat(String myUid, String otherUid) =>
      _api.getOrCreateChat(myUid, otherUid);

  // ── Messages ───────────────────────────────────────────────────────

  /// Stream of messages for a given chat.
  Stream<List<MessageModel>> getMessages(String chatId) =>
      _api.getMessages(chatId);

  /// Send a message.
  Future<String?> sendMessage(String chatId, MessageModel message) async {
    final error = await _api.sendMessage(chatId, message);
    notifyListeners();
    return error;
  }

  /// Mark all unread messages as read for the current user.
  Future<void> markAsRead(String chatId, String myUid) =>
      _api.markMessagesAsRead(chatId, myUid);

  /// Stream of total unread message count.
  Stream<int> getUnreadCount(String uid) => _api.getUnreadCount(uid);

  /// Stream of unread count for a specific chat.
  Stream<int> getUnreadCountForChat(String chatId, String myUid) =>
      _api.getUnreadCountForChat(chatId, myUid);
}
