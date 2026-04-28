import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/auth_provider.dart';

class DefaultAppBar extends StatelessWidget implements PreferredSizeWidget {
  const DefaultAppBar({super.key});

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight);

  Future<void> _signOut(BuildContext context) async {
    final authProvider = context.read<AuthProvider>();
    await authProvider.signOut();
  }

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
        icon: const Icon(Icons.add_box_outlined),
        color: Theme.of(context).colorScheme.secondary,
        onPressed: () {
        },
      ),
      actions: [
        IconButton(
          icon: const Icon(Icons.logout_outlined),
          color: Theme.of(context).colorScheme.secondary,
          onPressed: () => _signOut(context),
        ),
      ],
    );
  }
}
