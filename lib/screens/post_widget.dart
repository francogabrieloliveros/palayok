import 'package:flutter/material.dart';
import 'package:cmsc23/models/item_model.dart';
import 'package:cmsc23/providers/auth_provider.dart';
import 'package:cmsc23/providers/item_provider.dart';
import 'package:cmsc23/providers/messaging_provider.dart';
import 'package:cmsc23/providers/notification_provider.dart';
import 'package:provider/provider.dart';
import 'package:cmsc23/services/firebase_auth_api.dart';
import 'package:cmsc23/screens/suggested_recipe.dart';
import 'package:cmsc23/screens/chat_screen.dart';
import 'package:cached_network_image/cached_network_image.dart';

class PostWidget extends StatefulWidget {
  final ItemModel item;
  const PostWidget({super.key, required this.item});

  @override
  State<PostWidget> createState() => _PostWidgetState();
}

class _PostWidgetState extends State<PostWidget> {
  String? _username;

  @override
  void initState() {
    super.initState();
    _fetchUsername();
  }

  Future<void> _fetchUsername() async {
    final username = await context.read<AuthProvider>().getUsername(
      widget.item.ownerId,
    );
    if (mounted) {
      setState(() => _username = username);
    }
  }

  @override
  void dispose() {
    // TODO fill in future states
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        CachedNetworkImage(
          imageUrl: widget.item.imageUrl,
          width: double.infinity,
          height: 300,
          fit: BoxFit.cover,
          placeholder: (context, url) =>
              const Center(child: CircularProgressIndicator()),
          errorWidget: (context, url, error) => const Icon(Icons.error),
        ),
        Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '@$_username',
                style: TextStyle(
                  color: Theme.of(context).colorScheme.secondary,
                  fontWeight: FontWeight.bold,
                ),
              ),
              Text(
                widget.item.productName,
                style: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 8),

              Text(
                widget.item.description,
                textAlign: TextAlign.justify,
                style: TextStyle(color: Theme.of(context).colorScheme.tertiary),
              ),
              const SizedBox(height: 8),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: 10,
                children: [
                  Icon(
                    Icons.event_busy,
                    color: Theme.of(context).colorScheme.tertiary,
                  ),
                  Expanded(
                    child: Text(
                      '${widget.item.expirationDate.month}/${widget.item.expirationDate.day}/${widget.item.expirationDate.year}',
                      textAlign: TextAlign.justify,
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.tertiary,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: 10,
                children: [
                  Icon(
                    Icons.label,
                    color: Theme.of(context).colorScheme.tertiary,
                  ),
                  Expanded(
                    child: Text(
                      widget.item.tags.join(", "),
                      textAlign: TextAlign.justify,
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.tertiary,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              if (FirebaseAuthAPI.auth.currentUser?.uid != widget.item.ownerId)
                Row(
                  children: [
                    // ── Message button ──
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () async {
                          final myUid = FirebaseAuthAPI.auth.currentUser?.uid;
                          if (myUid == null) return;
                          final msgProv = context.read<MessagingProvider>();
                          final navigator = Navigator.of(context);
                          final chatId = await msgProv.getOrCreateChat(
                            myUid,
                            widget.item.ownerId,
                          );
                          if (!mounted) return;
                          navigator.push(
                            MaterialPageRoute(
                              builder: (_) => ChatScreen(
                                chatId: chatId,
                                otherUid: widget.item.ownerId,
                              ),
                            ),
                          );
                        },
                        icon: const Icon(Icons.chat_bubble_outline, size: 18),
                        label: const Text(
                          'Message',
                          style: TextStyle(fontWeight: FontWeight.bold),
                        ),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: Theme.of(
                            context,
                          ).colorScheme.secondary,
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          side: BorderSide(
                            color: Theme.of(context).colorScheme.secondary,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    // ── Request button ──
                    Expanded(
                      child: ElevatedButton(
                        onPressed: () async {
                          final itemProv = context.read<ItemProvider>();
                          final authProv = context.read<AuthProvider>();
                          final notifProv = context
                              .read<NotificationProvider>();
                          final messenger = ScaffoldMessenger.of(context);

                          final confirm = await showDialog<bool>(
                            context: context,
                            builder: (ctx) => AlertDialog(
                              title: const Text('Request this item?'),
                              content: Text(
                                'Send a request for "${widget.item.productName}"? '
                                'The owner will need to accept it.',
                              ),
                              actions: [
                                TextButton(
                                  onPressed: () => Navigator.pop(ctx, false),
                                  child: const Text('Cancel'),
                                ),
                                ElevatedButton(
                                  onPressed: () => Navigator.pop(ctx, true),
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: Theme.of(
                                      ctx,
                                    ).colorScheme.secondary,
                                  ),
                                  child: const Text('Request'),
                                ),
                              ],
                            ),
                          );

                          if (confirm != true || !mounted) return;

                          final claimerUid =
                              FirebaseAuthAPI.auth.currentUser!.uid;
                          final error = await itemProv.claimItem(
                            widget.item.id,
                            claimerUid,
                          );

                          if (error == null && mounted) {
                            final claimerUsername = await authProv.getUsername(
                              claimerUid,
                            );

                            if (!context.mounted) return;
                            notifProv.onItemRequested(
                              ownerUid: widget.item.ownerId,
                              claimerUsername: claimerUsername ?? 'Someone',
                              item: widget.item,
                            );
                          }

                          messenger.showSnackBar(
                            SnackBar(
                              content: Text(
                                error != null
                                    ? 'Failed to send request: $error'
                                    : 'Request sent! Waiting for owner to accept.',
                              ),
                            ),
                          );
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Theme.of(
                            context,
                          ).colorScheme.secondary,
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                        ),
                        child: const Text(
                          'Request',
                          style: TextStyle(fontWeight: FontWeight.bold),
                        ),
                      ),
                    ),
                  ],
                ),
              const SizedBox(height: 12),
              SuggestedRecipe(productName: widget.item.productName),
              const SizedBox(height: 12),
            ],
          ),
        ),
      ],
    );
  }
}
