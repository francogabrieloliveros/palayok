import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:cmsc23/providers/item_provider.dart';
import 'package:cmsc23/providers/auth_provider.dart';
import 'package:cmsc23/providers/notification_provider.dart';
import 'package:cmsc23/models/item_model.dart';
import 'package:cmsc23/services/firebase_auth_api.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:cmsc23/screens/qrcode_screen.dart';
import 'package:cmsc23/screens/qrscanner_screen.dart';
import 'package:cmsc23/services/push_notifications_service.dart';

class ReservationsScreen extends StatefulWidget {
  const ReservationsScreen({super.key});

  @override
  State<ReservationsScreen> createState() => _ReservationsScreenState();
}

class _ReservationsScreenState extends State<ReservationsScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    WidgetsBinding.instance.addPostFrameCallback((_) => _loadReservations());
  }

  void _loadReservations() {
    final uid = FirebaseAuthAPI.auth.currentUser?.uid;
    if (uid == null) return;
    final itemProv = context.read<ItemProvider>();
    itemProv.fetchClaimedItems(uid);
    itemProv.fetchMyReservedItems(uid);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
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
                Tab(text: 'My Reservations'),
                Tab(text: 'Incoming Requests'),
              ],
            ),
          ),
          const SizedBox(height: 8),
          // Tab views
          Expanded(
            child: TabBarView(
              controller: _tabController,
              children: [_buildClaimedTab(), _buildIncomingTab()],
            ),
          ),
        ],
      ),
    );
  }

  /// Items the current user has reserved from others.
  Widget _buildClaimedTab() {
    return Consumer<ItemProvider>(
      builder: (context, prov, _) {
        final stream = prov.claimedStream;
        if (stream == null) {
          return const Center(child: Text('Loading…'));
        }
        return StreamBuilder<List<ItemModel>>(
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
              return _emptyState(
                Icons.shopping_bag_outlined,
                'No reservations yet',
                'Items you reserve will appear here.',
              );
            }
            return ListView.builder(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              itemCount: snapshot.data!.length,
              itemBuilder: (ctx, i) =>
                  _buildReservationCard(snapshot.data![i], isClaimer: true),
            );
          },
        );
      },
    );
  }

  /// Items the current user owns that have been reserved by someone.
  Widget _buildIncomingTab() {
    return Consumer<ItemProvider>(
      builder: (context, prov, _) {
        final stream = prov.myReservedStream;
        if (stream == null) {
          return const Center(child: Text('Loading…'));
        }
        return StreamBuilder<List<ItemModel>>(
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
              return _emptyState(
                Icons.inbox_outlined,
                'No incoming requests',
                'When someone reserves your food, it will show here.',
              );
            }
            return ListView.builder(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              itemCount: snapshot.data!.length,
              itemBuilder: (ctx, i) =>
                  _buildReservationCard(snapshot.data![i], isClaimer: false),
            );
          },
        );
      },
    );
  }

  Widget _buildReservationCard(ItemModel item, {required bool isClaimer}) {
    final isPending = item.status == 'pending';

    return FutureBuilder<String?>(
      future: context.read<AuthProvider>().getUsername(
        isClaimer ? item.ownerId : (item.claimerId ?? ''),
      ),
      builder: (context, usernameSnap) {
        final otherUser = usernameSnap.data ?? '…';
        return Card(
          margin: const EdgeInsets.only(bottom: 12),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          elevation: 1,
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              children: [
                // Thumbnail
                ClipRRect(
                  borderRadius: BorderRadius.circular(10),
                  child: CachedNetworkImage(
                    imageUrl: item.imageUrl,
                    width: 72,
                    height: 72,
                    fit: BoxFit.cover,
                    placeholder: (context, url) => Container(
                      width: 72,
                      height: 72,
                      color: Colors.grey[200],
                      child: const Center(
                        child: CircularProgressIndicator(strokeWidth: 2),
                      ),
                    ),
                    errorWidget: (context, url, error) => Container(
                      width: 72,
                      height: 72,
                      color: Colors.grey[200],
                      child: const Icon(Icons.image, color: Colors.grey),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                // Details
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        item.productName,
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.bold,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        isClaimer
                            ? 'From @$otherUser'
                            : '${isPending ? "Requested" : "Reserved"} by @$otherUser',
                        style: TextStyle(
                          fontSize: 12,
                          color: Colors.grey.shade600,
                        ),
                      ),
                      const SizedBox(height: 4),
                      // Status badge — different for pending vs reserved
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: isPending
                              ? Colors.orange.shade50
                              : Theme.of(
                                  context,
                                ).colorScheme.primary.withValues(alpha: 0.15),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          isPending ? 'Pending' : 'Reserved',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: isPending
                                ? Colors.orange.shade700
                                : Theme.of(context).colorScheme.secondary,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                // Actions
                if (isClaimer)
                  isPending
                      ? IconButton(
                          onPressed: () => _withdrawRequest(item),
                          icon: Icon(
                            Icons.cancel_outlined,
                            color: Colors.red.shade400,
                          ),
                          tooltip: 'Withdraw request',
                        )
                      : Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            IconButton(
                              onPressed: () => Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) =>
                                      QRScannerScreen(expectedItemId: item.id),
                                ),
                              ),
                              icon: const Icon(
                                Icons.qr_code_scanner,
                                color: Color(0xFF0C5C2E),
                              ),
                              tooltip: 'Scan QR',
                            ),
                            IconButton(
                              onPressed: () => _withdrawRequest(item),
                              icon: Icon(
                                Icons.cancel_outlined,
                                color: Colors.red.shade400,
                              ),
                              tooltip: 'Cancel reservation',
                            ),
                          ],
                        )
                else if (isPending)
                  // Owner sees Accept + Reject for pending requests
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(
                        onPressed: () => _acceptRequest(item),
                        icon: Icon(
                          Icons.check_circle,
                          color: Theme.of(context).colorScheme.secondary,
                        ),
                        tooltip: 'Accept',
                      ),
                      IconButton(
                        onPressed: () => _rejectRequest(item),
                        icon: Icon(Icons.close, color: Colors.red.shade400),
                        tooltip: 'Reject',
                      ),
                    ],
                  )
                else
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(
                        onPressed: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => QRcodeScreen(item: item),
                          ),
                        ),
                        icon: const Icon(
                          Icons.qr_code,
                          color: Color(0xFF0C5C2E),
                        ),
                        tooltip: 'Show QR code',
                      ),
                      IconButton(
                        onPressed: () => _rejectRequest(item),
                        icon: Icon(
                          Icons.cancel_outlined,
                          color: Colors.red.shade400,
                        ),
                        tooltip: 'Cancel reservation',
                      ),
                    ],
                  ),
              ],
            ),
          ),
        );
      },
    );
  }

  Future<void> _withdrawRequest(ItemModel item) async {
    final itemProv = context.read<ItemProvider>();
    final messenger = ScaffoldMessenger.of(context);

    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Withdraw request?'),
        content: Text(
          'This will cancel your request for "${item.productName}".',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Keep'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red.shade600,
            ),
            child: const Text('Withdraw'),
          ),
        ],
      ),
    );

    if (confirm != true || !mounted) return;

    await itemProv.rejectClaim(item.id);
    messenger.showSnackBar(const SnackBar(content: Text('Request withdrawn.')));
  }

  Future<void> _acceptRequest(ItemModel item) async {
    final itemProv = context.read<ItemProvider>();
    final messenger = ScaffoldMessenger.of(context);

    // Pick Meetup Date
    final date = await showDatePicker(
      context: context,
      initialDate: DateTime.now(),
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 30)),
      helpText: 'Select Meetup Date',
    );
    if (date == null || !mounted) return;

    // Pick Meetup Time
    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.now(),
      helpText: 'Select Meetup Time',
    );
    if (time == null || !mounted) return;

    final meetupTime = DateTime(
      date.year,
      date.month,
      date.day,
      time.hour,
      time.minute,
    );

    // Ensure meetup time is in the future
    if (meetupTime.isBefore(DateTime.now())) {
      messenger.showSnackBar(
        const SnackBar(content: Text('Meetup time must be in the future.')),
      );
      return;
    }

    final error = await itemProv.acceptClaim(item.id, meetupTime);

    if (error != null) {
      messenger.showSnackBar(
        SnackBar(content: Text('Failed to accept: $error')),
      );
      return;
    }

    // Schedule local pickup reminder
    await PushNotificationService.schedulePickupReminder(
      item.productName,
      meetupTime,
    );

    // Notify the claimer their request was accepted
    if (item.claimerId != null && mounted) {
      context.read<NotificationProvider>().onClaimAccepted(
        claimerUid: item.claimerId!,
        item: item,
      );
    }

    messenger.showSnackBar(
      const SnackBar(content: Text('Request accepted! Item is now reserved.')),
    );
  }

  Future<void> _rejectRequest(ItemModel item) async {
    final itemProv = context.read<ItemProvider>();
    final messenger = ScaffoldMessenger.of(context);

    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Reject request?'),
        content: Text('This will make "${item.productName}" available again.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Keep'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red.shade600,
            ),
            child: const Text('Reject'),
          ),
        ],
      ),
    );

    if (confirm != true || !mounted) return;

    final claimerUid = item.claimerId;
    await itemProv.rejectClaim(item.id);

    if (claimerUid != null && mounted) {
      context.read<NotificationProvider>().onClaimRejected(
        claimerUid: claimerUid,
        item: item,
      );
    }

    messenger.showSnackBar(const SnackBar(content: Text('Request rejected.')));
  }

  Widget _emptyState(IconData icon, String title, String subtitle) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 56, color: Colors.grey.shade300),
            const SizedBox(height: 16),
            Text(
              title,
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w600,
                color: Colors.grey.shade600,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              subtitle,
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 13, color: Colors.grey.shade500),
            ),
          ],
        ),
      ),
    );
  }
}
