import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cmsc23/providers/messaging_provider.dart';

class DefaultNavBar extends StatelessWidget {
  final int selectedIndex;
  final ValueChanged<int> onTap;

  const DefaultNavBar({
    super.key,
    required this.selectedIndex,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final uid = FirebaseAuth.instance.currentUser?.uid;

    return BottomNavigationBar(
      currentIndex: selectedIndex,
      onTap: onTap,
      backgroundColor: Theme.of(context).colorScheme.surface,
      selectedItemColor: Theme.of(context).colorScheme.secondary,
      unselectedItemColor: Theme.of(context).colorScheme.tertiary,
      showSelectedLabels: false,
      showUnselectedLabels: false,
      type: BottomNavigationBarType.fixed,
      items: [
        const BottomNavigationBarItem(icon: Icon(Icons.restaurant), label: ''),
        const BottomNavigationBarItem(icon: Icon(Icons.bar_chart), label: ''),
        const BottomNavigationBarItem(
          icon: Icon(Icons.handshake_outlined),
          label: '',
        ),
        BottomNavigationBarItem(
          icon: uid == null
              ? const Icon(Icons.message_outlined)
              : StreamBuilder<int>(
                  stream: context.read<MessagingProvider>().getUnreadCount(uid),
                  builder: (context, snap) {
                    final count = snap.data ?? 0;
                    return Badge(
                      isLabelVisible: count > 0,
                      label: Text(
                        count > 99 ? '99+' : '$count',
                        style: const TextStyle(fontSize: 10),
                      ),
                      backgroundColor: const Color(0xFF22C55E),
                      child: const Icon(Icons.message_outlined),
                    );
                  },
                ),
          label: '',
        ),
        const BottomNavigationBarItem(icon: Icon(Icons.person), label: ''),
      ],
      iconSize: 28,
    );
  }
}
