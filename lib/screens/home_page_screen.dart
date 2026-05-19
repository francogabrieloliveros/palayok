import 'package:cmsc23/providers/notification_provider.dart';
import 'package:cmsc23/screens/default_nav_bar.dart';
import 'package:cmsc23/screens/leaderboards_screen.dart';
import 'package:cmsc23/screens/main_feed_screen.dart';
import 'package:cmsc23/screens/messages_screen.dart';
import 'package:cmsc23/screens/profile_screen.dart';
import 'package:cmsc23/screens/reservations_screen.dart';
import 'package:flutter/material.dart';
import 'package:cmsc23/screens/default_app_bar.dart';
import 'package:provider/provider.dart';
import 'package:cmsc23/services/push_notifications_service.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  List<Widget> pages = [
    MainFeed(),
    LeaderboardsScreen(),
    ReservationsScreen(),
    MessagesScreen(),
    ProfileScreen(),
  ];
  int _selectedIndex = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<NotificationProvider>().fetchNotifications();
      PushNotificationService.initialize();
    });
  }

  @override
  void dispose() {
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: DefaultAppBar(),
      body: pages[_selectedIndex],
      bottomNavigationBar: DefaultNavBar(
        selectedIndex: _selectedIndex,
        onTap: (index) => setState(() => _selectedIndex = index),
      ),
    );
  }
}
