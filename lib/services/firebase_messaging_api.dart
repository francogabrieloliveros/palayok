import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/chat_model.dart';
import '../models/message_model.dart';

class FirebaseMessagingAPI {
  static final FirebaseFirestore db = FirebaseFirestore.instance;

  // ── Chats ──────────────────────────────────────────────────────────

  /// Real-time stream of all chats the current user participates in,
  /// ordered by most-recent message first.
  Stream<List<ChatModel>> getChats(String uid) {
    return db
        .collection('chats')
        .where('participants', arrayContains: uid)
        .snapshots()
        .map((snapshot) {
          final chats = snapshot.docs
              .map((doc) => ChatModel.fromMap(doc.data(), doc.id))
              .toList();
          // Sort client-side to avoid requiring a composite index
          chats.sort((a, b) => b.lastMessageAt.compareTo(a.lastMessageAt));
          return chats;
        });
  }

  /// Find an existing 1-on-1 chat between two users, or create one.
  Future<String> getOrCreateChat(String myUid, String otherUid) async {
    // Check if a chat already exists between these two users
    final query = await db
        .collection('chats')
        .where('participants', arrayContains: myUid)
        .get();

    for (final doc in query.docs) {
      final participants = List<String>.from(doc['participants'] ?? []);
      if (participants.contains(otherUid)) {
        return doc.id; // existing chat
      }
    }

    // Create a new chat document
    final chat = ChatModel(
      id: '',
      participants: [myUid, otherUid],
      lastMessage: '',
      lastMessageAt: DateTime.now(),
      lastSenderId: '',
    );

    final docRef = await db.collection('chats').add(chat.toMap());
    return docRef.id;
  }

  // ── Messages ───────────────────────────────────────────────────────

  /// Real-time stream of messages for a specific chat, ordered oldest → newest.
  Stream<List<MessageModel>> getMessages(String chatId) {
    return db
        .collection('chats')
        .doc(chatId)
        .collection('messages')
        .orderBy('sentAt', descending: false)
        .snapshots()
        .map(
          (snapshot) => snapshot.docs
              .map((doc) => MessageModel.fromMap(doc.data(), doc.id))
              .toList(),
        );
  }

  /// Send a message and update the parent chat's last-message metadata.
  Future<String?> sendMessage(String chatId, MessageModel message) async {
    try {
      await db
          .collection('chats')
          .doc(chatId)
          .collection('messages')
          .add(message.toMap());

      // Update chat metadata for the conversations list
      await db.collection('chats').doc(chatId).update({
        'lastMessage': message.text,
        'lastMessageAt': message.sentAt.toIso8601String(),
        'lastSenderId': message.senderId,
      });

      return null;
    } catch (e) {
      return e.toString();
    }
  }

  /// Mark all messages from the other user as read in this chat.
  Future<void> markMessagesAsRead(String chatId, String myUid) async {
    // Query only by isRead to avoid composite index requirement,
    // then filter out own messages client-side.
    final snapshot = await db
        .collection('chats')
        .doc(chatId)
        .collection('messages')
        .where('isRead', isEqualTo: false)
        .get();

    final batch = db.batch();
    for (final doc in snapshot.docs) {
      if (doc['senderId'] != myUid) {
        batch.update(doc.reference, {'isRead': true});
      }
    }
    await batch.commit();
  }

  /// Stream of unread count for a specific chat.
  Stream<int> getUnreadCountForChat(String chatId, String myUid) {
    return db
        .collection('chats')
        .doc(chatId)
        .collection('messages')
        .where('isRead', isEqualTo: false)
        .snapshots()
        .map(
          (snapshot) =>
              snapshot.docs.where((doc) => doc['senderId'] != myUid).length,
        );
  }

  /// Stream of unread message count for the current user across all chats.
  Stream<int> getUnreadCount(String uid) {
    return getChats(uid).asyncMap((chats) async {
      int total = 0;
      for (final chat in chats) {
        final snapshot = await db
            .collection('chats')
            .doc(chat.id)
            .collection('messages')
            .where('isRead', isEqualTo: false)
            .get();
        total += snapshot.docs.where((doc) => doc['senderId'] != uid).length;
      }
      return total;
    });
  }
}
