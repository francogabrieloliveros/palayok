import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:firebase_auth/firebase_auth.dart';

import 'package:cmsc23/models/chat_model.dart';
import 'package:cmsc23/providers/messaging_provider.dart';
import 'package:cmsc23/providers/auth_provider.dart' as ap;
import 'package:cmsc23/screens/chat_screen.dart';

class MessagesScreen extends StatefulWidget {
  const MessagesScreen({super.key});

  @override
  State<MessagesScreen> createState() => _MessagesScreenState();
}

class _MessagesScreenState extends State<MessagesScreen> {

  // Cache of uid → username
  final Map<String, String> _usernameCache = {};
  // Cache of uid → profileImageUrl
  final Map<String, String?> _profileImageCache = {};

  Future<String> _getUsername(String uid) async {
    if (_usernameCache.containsKey(uid)) return _usernameCache[uid]!;
    final name = await context.read<ap.AuthProvider>().getUsername(uid);
    _usernameCache[uid] = name ?? 'User';
    return _usernameCache[uid]!;
  }

  Future<String?> _getProfileImage(String uid) async {
    if (_profileImageCache.containsKey(uid)) return _profileImageCache[uid];
    final info = await context
        .read<ap.AuthProvider>()
        .authService
        .getCurrentUserInfo(uid);
    _profileImageCache[uid] = info?['profileImageUrl'];
    return _profileImageCache[uid];
  }

  @override
  Widget build(BuildContext context) {
    final green = Theme.of(context).colorScheme.secondary;
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) {
      return const Center(child: Text('Please log in'));
    }

    final messagingProvider = context.read<MessagingProvider>();

    return SafeArea(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ── Header ──
          Padding(
            padding: EdgeInsets.fromLTRB(20, 20, 20, 4),
            child: Text(
              'Messages',
              style: TextStyle(
                fontSize: 26,
                fontWeight: FontWeight.bold,
                color: Theme.of(context).colorScheme.onSurface,
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
            child: Text(
              'Your conversations',
              style: TextStyle(fontSize: 14, color: Colors.grey.shade500),
            ),
          ),

          // ── Chat list ──
          Expanded(
            child: StreamBuilder<List<ChatModel>>(
              stream: messagingProvider.getChats(uid),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return Center(
                    child: CircularProgressIndicator(color: green),
                  );
                }
                if (snapshot.hasError) {
                  return Center(child: Text('Error: ${snapshot.error}'));
                }

                final chats = snapshot.data ?? [];

                if (chats.isEmpty) {
                  return Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.forum_outlined,
                          size: 72,
                          color: Colors.grey.shade300,
                        ),
                        const SizedBox(height: 16),
                        Text(
                          'No conversations yet',
                          style: TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w600,
                            color: Colors.grey.shade500,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          'Message someone from a food post\nto get started!',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 14,
                            color: Colors.grey.shade400,
                          ),
                        ),
                      ],
                    ),
                  );
                }

                return ListView.separated(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  itemCount: chats.length,
                  separatorBuilder: (_, _) => Divider(
                    height: 1,
                    indent: 72,
                    color: Colors.grey.shade200,
                  ),
                  itemBuilder: (context, index) {
                    final chat = chats[index];
                    final otherUid = chat.otherUid(uid);

                    return FutureBuilder<List<dynamic>>(
                      future: Future.wait([
                        _getUsername(otherUid),
                        _getProfileImage(otherUid),
                      ]),
                      builder: (context, userSnap) {
                        final username = userSnap.data?[0] as String? ?? '…';
                        final profileImage = userSnap.data?[1] as String?;

                        final isMyLastMsg = chat.lastSenderId == uid;
                        final preview = chat.lastMessage.isEmpty
                            ? 'Tap to start chatting'
                            : (isMyLastMsg
                                  ? 'You: ${chat.lastMessage}'
                                  : chat.lastMessage);

                        return _ChatTile(
                          username: username,
                          profileImageUrl: profileImage,
                          preview: preview,
                          time: _formatTime(chat.lastMessageAt),
                          chatId: chat.id,
                          myUid: uid,
                          onTap: () {
                            // Mark as read immediately on tap
                            messagingProvider.markAsRead(chat.id, uid);
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => ChatScreen(
                                  chatId: chat.id,
                                  otherUid: otherUid,
                                ),
                              ),
                            );
                          },
                        );
                      },
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  String _formatTime(DateTime dt) {
    final now = DateTime.now();
    final diff = now.difference(dt);

    if (diff.inMinutes < 1) return 'now';
    if (diff.inHours < 1) return '${diff.inMinutes}m';
    if (diff.inHours < 24) return '${diff.inHours}h';
    if (diff.inDays < 7) return '${diff.inDays}d';
    return '${dt.month}/${dt.day}';
  }
}

// ── Chat list tile ───────────────────────────────────────────────────

class _ChatTile extends StatelessWidget {
  final String username;
  final String? profileImageUrl;
  final String preview;
  final String time;
  final String chatId;
  final String myUid;
  final VoidCallback onTap;
  

  const _ChatTile({
    required this.username,
    this.profileImageUrl,
    required this.preview,
    required this.time,
    required this.chatId,
    required this.myUid,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final green = Theme.of(context).colorScheme.primary;
    final messagingProvider = context.read<MessagingProvider>();

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 4),
        child: Row(
          children: [
            // Avatar with unread dot overlay
            Stack(
              children: [
                CircleAvatar(
                  radius: 26,
                  backgroundColor: Colors.grey.shade200,
                  backgroundImage:
                      profileImageUrl != null && profileImageUrl!.isNotEmpty
                      ? NetworkImage(profileImageUrl!)
                      : null,
                  child: profileImageUrl == null || profileImageUrl!.isEmpty
                      ? const Icon(Icons.person, size: 26, color: Colors.grey)
                      : null,
                ),
                // Green unread dot on avatar
                StreamBuilder<int>(
                  stream: messagingProvider.getUnreadCountForChat(
                    chatId,
                    myUid,
                  ),
                  builder: (context, snap) {
                    final count = snap.data ?? 0;
                    if (count == 0) return const SizedBox.shrink();
                    return Positioned(
                      right: 0,
                      top: 0,
                      child: Container(
                        width: 14,
                        height: 14,
                        decoration: BoxDecoration(
                          color: green,
                          shape: BoxShape.circle,
                        ),
                      ),
                    );
                  },
                ),
              ],
            ),
            const SizedBox(width: 14),
            Expanded(
              child: StreamBuilder<int>(
                stream: messagingProvider.getUnreadCountForChat(chatId, myUid),
                builder: (context, snap) {
                  final unread = snap.data ?? 0;
                  final hasUnread = unread > 0;
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        username,
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: hasUnread
                              ? FontWeight.w800
                              : FontWeight.w600,
                          color: Theme.of(context).colorScheme.onSurface,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 3),
                      Text(
                        preview,
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: hasUnread
                              ? FontWeight.w600
                              : FontWeight.normal,
                          color: hasUnread
                              ? Theme.of(context).colorScheme.onSurface
                              : Colors.grey.shade600,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  );
                },
              ),
            ),
            const SizedBox(width: 8),
            // Time + unread badge column
            StreamBuilder<int>(
              stream: messagingProvider.getUnreadCountForChat(chatId, myUid),
              builder: (context, snap) {
                final count = snap.data ?? 0;
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      time,
                      style: TextStyle(
                        fontSize: 12,
                        color: count > 0
                            ? green
                            : Colors.grey.shade400,
                        fontWeight: count > 0
                            ? FontWeight.w600
                            : FontWeight.normal,
                      ),
                    ),
                    if (count > 0) ...[
                      const SizedBox(height: 4),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 7,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: green,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          count > 99 ? '99+' : '$count',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ],
                  ],
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}
