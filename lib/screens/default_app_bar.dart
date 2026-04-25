import 'package:flutter/material.dart';

class DefaultAppBar extends StatelessWidget implements PreferredSizeWidget {
  const DefaultAppBar({super.key});

  // Added just to abstract app bar
  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight);

  @override
  Widget build(BuildContext context) {
    return AppBar(
      title: Text(
        'ELBITES',
        style: TextStyle(
          fontWeight: FontWeight.bold,
          letterSpacing: -1,
          color: Theme.of(context).colorScheme.secondary,
        ),
      ),
      centerTitle: true,
      leading: IconButton(
        icon: Icon(Icons.add_box_outlined),
        color: Theme.of(context).colorScheme.secondary,
        onPressed: () {
          // TODO: Add food page
        },
      ),
      actions: [
        IconButton(
          icon: const Icon(Icons.notifications_none_outlined),
          color: Theme.of(context).colorScheme.secondary,
          onPressed: () {
            // TODO: Notifications page
          },
        ),
      ],
    );
  }
}
