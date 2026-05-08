import 'package:flutter/material.dart';
import 'package:cmsc23/models/item_model.dart';
import 'package:cmsc23/providers/auth_provider.dart';
import 'package:cmsc23/providers/item_provider.dart';
import 'package:provider/provider.dart';
import 'package:cmsc23/services/firebase_auth_api.dart';
import 'package:cmsc23/screens/suggested_recipe.dart';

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
        Image.network(
          widget.item.imageUrl,
          width: double.infinity,
          height: 300,
          fit: BoxFit.cover,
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
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () {
                    ItemProvider().claimItem(
                      widget.item.id,
                      FirebaseAuthAPI.auth.currentUser!.uid,
                    );
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Theme.of(context).colorScheme.secondary,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                  child: const Text(
                    'Reserve',
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                ),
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
