class ChatModel {
  final String id;
  final List<String> participants; // exactly 2 UIDs
  final String lastMessage;
  final DateTime lastMessageAt;
  final String lastSenderId;

  ChatModel({
    required this.id,
    required this.participants,
    required this.lastMessage,
    required this.lastMessageAt,
    required this.lastSenderId,
  });

  Map<String, dynamic> toMap() {
    return {
      'participants': participants,
      'lastMessage': lastMessage,
      'lastMessageAt': lastMessageAt.toIso8601String(),
      'lastSenderId': lastSenderId,
    };
  }

  factory ChatModel.fromMap(Map<String, dynamic> map, String documentId) {
    return ChatModel(
      id: documentId,
      participants: List<String>.from(map['participants'] ?? []),
      lastMessage: map['lastMessage'] ?? '',
      lastMessageAt: DateTime.parse(
        map['lastMessageAt'] ?? DateTime.now().toIso8601String(),
      ),
      lastSenderId: map['lastSenderId'] ?? '',
    );
  }

  /// Returns the other participant's UID given the current user's UID.
  String otherUid(String myUid) =>
      participants.firstWhere((uid) => uid != myUid, orElse: () => '');
}
