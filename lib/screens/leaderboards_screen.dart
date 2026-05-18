import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:cmsc23/providers/auth_provider.dart';
import 'package:cmsc23/models/user_model.dart';

class LeaderboardsScreen extends StatefulWidget {
  const LeaderboardsScreen({super.key});

  @override
  State<LeaderboardsScreen> createState() => _LeaderboardsScreenState();
}

class _LeaderboardsScreenState extends State<LeaderboardsScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<AuthProvider>().fetchLeaderboard();
    });
  }

  /// Returns badge info based on the user's shared amount.
  static Map<String, dynamic> _getBadge(int sharedAmount) {
    if (sharedAmount >= 50) {
      return {'label': 'Fruitful', 'emoji': '🍎', 'color': Colors.red.shade400};
    } else if (sharedAmount >= 25) {
      return {
        'label': 'Blooming',
        'emoji': '🌻',
        'color': Colors.amber.shade600,
      };
    } else if (sharedAmount >= 10) {
      return {'label': 'Sprout', 'emoji': '🌿', 'color': Colors.green.shade600};
    } else if (sharedAmount >= 1) {
      return {
        'label': 'Seedling',
        'emoji': '🌱',
        'color': Colors.green.shade400,
      };
    }
    return {'label': 'No badge yet', 'emoji': '—', 'color': Colors.grey};
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: EdgeInsets.fromLTRB(16, 16, 16, 4),
            child: Text(
              'Top Contributors',
              style: TextStyle(
                fontSize: 26,
                fontWeight: FontWeight.bold,
                color: Theme.of(context).colorScheme.onSurface,
              ),
            ),
          ),
          const SizedBox(height: 8),
          _buildBadgeLegend(),
          const SizedBox(height: 12),
          Expanded(child: _buildList()),
        ],
      ),
    );
  }

  /// Badge legend shown at the top of the screen.
  Widget _buildBadgeLegend() {
    final badges = [
      {'emoji': '🌱', 'label': 'Seedling', 'range': '1–9'},
      {'emoji': '🌿', 'label': 'Sprout', 'range': '10–24'},
      {'emoji': '🌻', 'label': 'Blooming', 'range': '25–49'},
      {'emoji': '🍎', 'label': 'Fruitful', 'range': '50+'},
    ];

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.primary.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: badges
            .map(
              (b) => Column(
                children: [
                  Text(b['emoji']!, style: const TextStyle(fontSize: 20)),
                  const SizedBox(height: 2),
                  Text(
                    b['label']!,
                    style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  Text(
                    b['range']!,
                    style: TextStyle(fontSize: 10, color: Colors.grey.shade600),
                  ),
                ],
              ),
            )
            .toList(),
      ),
    );
  }

  /// Ranked list of users by shared amount.
  Widget _buildList() {
    return Consumer<AuthProvider>(
      builder: (context, prov, _) {
        final stream = prov.leaderboardStream;
        if (stream == null) {
          return const Center(child: CircularProgressIndicator());
        }
        return StreamBuilder<List<UserModel>>(
          stream: stream,
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return Center(
                child: CircularProgressIndicator(
                  color: Theme.of(context).colorScheme.secondary,
                ),
              );
            }
            final users = (snapshot.data ?? [])
                .where((u) => u.sharedAmount > 0)
                .toList();
            if (users.isEmpty) {
              return Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.emoji_events_outlined,
                      size: 56,
                      color: Colors.grey.shade300,
                    ),
                    const SizedBox(height: 16),
                    Text(
                      'No contributors yet',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                        color: Colors.grey.shade600,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Be the first to share food!',
                      style: TextStyle(
                        fontSize: 13,
                        color: Colors.grey.shade500,
                      ),
                    ),
                  ],
                ),
              );
            }
            return Container(
              margin: const EdgeInsets.symmetric(horizontal: 16),
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.surface,
                borderRadius: BorderRadius.circular(16),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.05),
                    blurRadius: 8,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: Column(
                children: [
                  // Header row
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 20,
                      vertical: 14,
                    ),
                    child: Row(
                      children: [
                        SizedBox(
                          width: 48,
                          child: Text(
                            'RANK',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              color: Colors.grey.shade400,
                              letterSpacing: 1,
                            ),
                          ),
                        ),
                        Expanded(
                          child: Text(
                            'CONTRIBUTOR',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              color: Colors.grey.shade400,
                              letterSpacing: 1,
                            ),
                          ),
                        ),
                        Text(
                          'SHARES',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            color: Colors.grey.shade400,
                            letterSpacing: 1,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const Divider(height: 1),
                  // Scrollable list of ranked users
                  Expanded(
                    child: ListView.separated(
                      padding: EdgeInsets.zero,
                      itemCount: users.length,
                      separatorBuilder: (_, _) =>
                          const Divider(height: 1, indent: 20, endIndent: 20),
                      itemBuilder: (ctx, i) => _buildRow(users[i], i),
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  /// Single row in the leaderboard.
  Widget _buildRow(UserModel user, int index) {
    final badge = _getBadge(user.sharedAmount);
    final isTopThree = index < 3;
    final rankColors = [
      Colors.amber,
      Colors.grey.shade400,
      Colors.brown.shade300,
    ];

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
      child: Row(
        children: [
          // Rank number or trophy for top 3
          SizedBox(
            width: 48,
            child: isTopThree
                ? Icon(Icons.emoji_events, color: rankColors[index], size: 22)
                : Text(
                    '${index + 1}',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: Colors.grey.shade500,
                    ),
                  ),
          ),
          // Username and badge
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '@${user.username}',
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 2),
                Row(
                  children: [
                    Text(badge['emoji']!, style: const TextStyle(fontSize: 12)),
                    const SizedBox(width: 4),
                    Text(
                      badge['label']!,
                      style: TextStyle(
                        fontSize: 11,
                        color: badge['color'] as Color,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          // Share count
          Text(
            '${user.sharedAmount}',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: Theme.of(context).colorScheme.secondary,
            ),
          ),
        ],
      ),
    );
  }
}
