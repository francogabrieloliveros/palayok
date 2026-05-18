import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:cmsc23/models/notification_model.dart';
import 'package:cmsc23/providers/notification_provider.dart';

class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({super.key});

  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;

  // Tab index → notification type
  final List<String> _tabTypes = ['suggestion', 'request', 'pickup'];

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);

    // Mark current tab's notifications as read when tab changes
    _tabController.addListener(() {
      if (!_tabController.indexIsChanging) return;
      _markCurrentTabAsRead(_tabController.index);
    });

    // Mark first tab as read on open
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _markCurrentTabAsRead(0);
    });
  }

  void _markCurrentTabAsRead(int index) {
    context.read<NotificationProvider>().markAllAsRead(_tabTypes[index]);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: Icon(
            Icons.arrow_back,
            color: Theme.of(context).colorScheme.secondary,
          ),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          'Notifications',
          style: TextStyle(
            color: Theme.of(context).colorScheme.secondary,
            fontWeight: FontWeight.bold,
            fontSize: 18,
          ),
        ),
        centerTitle: true,
      ),
      body: SafeArea(
        child: Column(
          children: [
            // Tab bar
            Container(
              margin: const EdgeInsets.fromLTRB(16, 8, 16, 0),
              decoration: BoxDecoration(
                color: Colors.grey[200],
                borderRadius: BorderRadius.circular(12),
              ),
              child: TabBar(
                controller: _tabController,
                indicator: BoxDecoration(
                  color: Theme.of(context).colorScheme.secondary,
                  borderRadius: BorderRadius.circular(12),
                ),
                indicatorSize: TabBarIndicatorSize.tab,
                labelColor: Colors.white,
                unselectedLabelColor: Colors.black54,
                labelStyle: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
                dividerColor: Colors.transparent,
                tabs: const [
                  Tab(text: 'Suggestions'),
                  Tab(text: 'Requests'),
                  Tab(text: 'Pickup'),
                ],
              ),
            ),
            const SizedBox(height: 8),
            // Tab views
            Expanded(
              child: TabBarView(
                controller: _tabController,
                children: [
                  _buildNotificationTab('suggestion'),
                  _buildNotificationTab('request'),
                  _buildNotificationTab('pickup'),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildNotificationTab(String type) {
    final notifProv = context.watch<NotificationProvider>();
    Stream<List<NotificationModel>>? stream;

    if (type == 'suggestion') stream = notifProv.suggestionStream;
    if (type == 'request') stream = notifProv.requestStream;
    if (type == 'pickup') stream = notifProv.pickupStream;

    if (stream == null) {
      return const Center(child: CircularProgressIndicator());
    }

    return StreamBuilder<List<NotificationModel>>(
      stream: stream,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return Center(
            child: CircularProgressIndicator(
              color: Theme.of(context).colorScheme.secondary,
            ),
          );
        }
        if (!snapshot.hasData || snapshot.data!.isEmpty) {
          return _emptyState(type);
        }

        final notifications = snapshot.data!;
        return ListView.builder(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          itemCount: notifications.length,
          itemBuilder: (ctx, i) => _buildNotificationCard(notifications[i]),
        );
      },
    );
  }

  Widget _buildNotificationCard(NotificationModel notif) {
    final green = Theme.of(context).colorScheme.secondary;
    final isUnread = !notif.isRead;

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: isUnread
            ? Theme.of(context).colorScheme.primary.withValues(alpha: 0.08)
            : Theme.of(context).colorScheme.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: isUnread
              ? green.withValues(alpha: 0.3)
              : Colors.grey.shade200,
        ),
      ),
      child: ListTile(
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        leading: Container(
          width: 42,
          height: 42,
          decoration: BoxDecoration(
            color: green.withValues(alpha: 0.12),
            shape: BoxShape.circle,
          ),
          child: Icon(_iconForType(notif.type), color: green, size: 20),
        ),
        title: Text(
          notif.title,
          style: TextStyle(
            fontSize: 14,
            fontWeight: isUnread ? FontWeight.bold : FontWeight.w500,
            color: Theme.of(context).colorScheme.onSurface,
          ),
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 2),
            Text(
              notif.body,
              style: TextStyle(
                fontSize: 13,
                color: Theme.of(context)
                    .colorScheme
                    .onSurface
                    .withValues(alpha: 0.7),
              ),
            ),
            const SizedBox(height: 4),
            Text(
              _formatTime(notif.createdAt),
              style: TextStyle(fontSize: 11, color: Colors.grey.shade500),
            ),
          ],
        ),
        // Unread dot
        trailing: isUnread
            ? Container(
                width: 8,
                height: 8,
                decoration:
                    BoxDecoration(color: green, shape: BoxShape.circle),
              )
            : null,
        onTap: () {
          if (isUnread) {
            context.read<NotificationProvider>().markAsRead(notif.id);
          }
        },
      ),
    );
  }

  IconData _iconForType(String type) {
    switch (type) {
      case 'suggestion':
        return Icons.lightbulb_outline;
      case 'request':
        return Icons.inbox_outlined;
      case 'pickup':
        return Icons.directions_walk_outlined;
      default:
        return Icons.notifications_outlined;
    }
  }

  String _formatTime(DateTime time) {
    final now = DateTime.now();
    final diff = now.difference(time);

    if (diff.inMinutes < 1) return 'Just now';
    if (diff.inMinutes < 60) return '${diff.inMinutes}m ago';
    if (diff.inHours < 24) return '${diff.inHours}h ago';
    if (diff.inDays == 1) return 'Yesterday';
    return '${time.month}/${time.day}/${time.year}';
  }

  Widget _emptyState(String type) {
    final configs = {
      'suggestion': (
        Icons.lightbulb_outline,
        'No suggestions yet',
        'When new items matching your dietary preferences are posted nearby, they\'ll appear here.',
      ),
      'request': (
        Icons.inbox_outlined,
        'No request notifications yet',
        'Updates about incoming requests on your items will appear here.',
      ),
      'pickup': (
        Icons.directions_walk_outlined,
        'No pickup reminders yet',
        'Reminders for your upcoming exchanges will appear here.',
      ),
    };

    final config = configs[type]!;

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(config.$1, size: 56, color: Colors.grey.shade300),
            const SizedBox(height: 16),
            Text(
              config.$2,
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w600,
                color: Colors.grey.shade600,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              config.$3,
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 13, color: Colors.grey.shade500),
            ),
          ],
        ),
      ),
    );
  }
}