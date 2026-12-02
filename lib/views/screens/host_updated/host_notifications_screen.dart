import 'package:flutter/material.dart';

/// Host Notifications screen matching Figma screen 88246855.
///
/// Currently backed by local static/mock data; structured so a live
/// host notifications API can be plugged in without changing the UI.
class HostNotificationsScreen extends StatefulWidget {
  const HostNotificationsScreen({super.key});

  @override
  State<HostNotificationsScreen> createState() =>
      _HostNotificationsScreenState();
}

class _HostNotificationsScreenState extends State<HostNotificationsScreen> {
  String _selectedFilter = 'ALL';

  static const List<String> _filters = ['ALL', 'read', 'unread'];

  final List<Map<String, dynamic>> _notifications = [
    {
      'id': 'hn-1',
      'title': 'New Booking Received',
      'subtitle': 'Jaipur Heritage Villa • 2 Nights (14–16 Dec)',
      'time': '2m ago',
      'type': 'booking',
      'read': false,
    },
    {
      'id': 'hn-2',
      'title': 'Booking Confirmed',
      'subtitle': 'Ramesh Varma confirmed stay at Lakeview Suite',
      'time': '18m ago',
      'type': 'confirmed',
      'read': false,
    },
    {
      'id': 'hn-3',
      'title': 'Payout Processed',
      'subtitle': '₹14,500 settled to your linked bank account',
      'time': '1h ago',
      'type': 'payout',
      'read': false,
    },
    {
      'id': 'hn-4',
      'title': 'Listing Approved',
      'subtitle': 'Royal Courtyard Event Hall is now live on Zaatra',
      'time': '3h ago',
      'type': 'listing',
      'read': true,
    },
    {
      'id': 'hn-5',
      'title': 'Guest Review Received',
      'subtitle': 'Ananya Sharma rated Jaipur Heritage Villa 5.0 ★',
      'time': '1d ago',
      'type': 'review',
      'read': true,
    },
    {
      'id': 'hn-6',
      'title': 'Check-in Reminder',
      'subtitle': 'Vikram Singh checks in tomorrow at 2:00 PM',
      'time': '2d ago',
      'type': 'reminder',
      'read': true,
    },
  ];

  String _filterLabel(String filter) {
    switch (filter) {
      case 'ALL':
        return 'ALL';
      case 'read':
        return 'Read';
      case 'unread':
        return 'Unread';
      default:
        return filter;
    }
  }

  List<Map<String, dynamic>> get _filteredNotifications {
    if (_selectedFilter == 'read') {
      return _notifications.where((n) => n['read'] == true).toList();
    }
    if (_selectedFilter == 'unread') {
      return _notifications.where((n) => n['read'] == false).toList();
    }
    return _notifications;
  }

  IconData _iconForType(String type) {
    switch (type) {
      case 'booking':
        return Icons.calendar_today_rounded;
      case 'confirmed':
        return Icons.check_circle_outline_rounded;
      case 'payout':
        return Icons.account_balance_wallet_outlined;
      case 'listing':
        return Icons.home_work_outlined;
      case 'review':
        return Icons.star_outline_rounded;
      case 'reminder':
        return Icons.notifications_active_outlined;
      default:
        return Icons.notifications_none_rounded;
    }
  }

  void _markAsRead(String id) {
    setState(() {
      final index = _notifications.indexWhere((n) => n['id'] == id);
      if (index != -1) {
        _notifications[index]['read'] = true;
      }
    });
  }

  void _markAllAsRead() {
    setState(() {
      for (final n in _notifications) {
        n['read'] = true;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final items = _filteredNotifications;
    final hasUnread = _notifications.any((n) => n['read'] == false);

    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Column(
          children: [
            // Top bar matching Figma 88246855
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
              child: Row(
                children: [
                  IconButton(
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(
                      Icons.arrow_back_ios_new_rounded,
                      size: 20,
                      color: Color(0xFF1E1E24),
                    ),
                    tooltip: 'Back',
                  ),
                  const Expanded(
                    child: Text(
                      'Notification',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFF1E1E24),
                      ),
                    ),
                  ),
                  PopupMenuButton<String>(
                    initialValue: _selectedFilter,
                    onSelected: (value) {
                      setState(() {
                        _selectedFilter = value;
                      });
                    },
                    itemBuilder: (context) => _filters
                        .map(
                          (f) => PopupMenuItem<String>(
                            value: f,
                            child: Text(_filterLabel(f)),
                          ),
                        )
                        .toList(),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF5F5F7),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: const Color(0xFFE2E2E8)),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            _filterLabel(_selectedFilter),
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: Color(0xFF1E1E24),
                            ),
                          ),
                          const SizedBox(width: 4),
                          const Icon(
                            Icons.keyboard_arrow_down_rounded,
                            size: 16,
                            color: Color(0xFF1E1E24),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),

            if (hasUnread)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24),
                child: Align(
                  alignment: Alignment.centerRight,
                  child: TextButton(
                    onPressed: _markAllAsRead,
                    style: TextButton.styleFrom(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      minimumSize: Size.zero,
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    ),
                    child: const Text(
                      'Mark all as read',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                        color: Color(0xFF1565C0),
                      ),
                    ),
                  ),
                ),
              ),

            const SizedBox(height: 4),

            Expanded(
              child: items.isEmpty
                  ? Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(
                            Icons.notifications_none_rounded,
                            size: 48,
                            color: Color(0xFFB0B3BC),
                          ),
                          const SizedBox(height: 12),
                          Text(
                            'No ${_selectedFilter == 'ALL' ? '' : '${_filterLabel(_selectedFilter).toLowerCase()} '}notifications',
                            style: const TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w500,
                              color: Color(0xFF6E717C),
                            ),
                          ),
                        ],
                      ),
                    )
                  : ListView.separated(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 20,
                        vertical: 8,
                      ),
                      itemCount: items.length,
                      separatorBuilder: (_, __) => const Divider(
                        height: 1,
                        thickness: 1,
                        color: Color(0xFFEEEEF2),
                      ),
                      itemBuilder: (context, index) {
                        final item = items[index];
                        final isRead = item['read'] == true;
                        final type = (item['type'] ?? 'system').toString();

                        return InkWell(
                          onTap: () => _markAsRead(item['id'].toString()),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(vertical: 16),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Container(
                                  width: 30,
                                  height: 30,
                                  decoration: BoxDecoration(
                                    color: isRead
                                        ? const Color(0xFFF3F4F6)
                                        : const Color(0xFFE8F1FC),
                                    shape: BoxShape.circle,
                                  ),
                                  child: Icon(
                                    _iconForType(type),
                                    size: 16,
                                    color: isRead
                                        ? const Color(0xFF6E717C)
                                        : const Color(0xFF1565C0),
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        item['title'].toString(),
                                        style: TextStyle(
                                          fontSize: 14,
                                          fontWeight: isRead
                                              ? FontWeight.w500
                                              : FontWeight.w600,
                                          color: const Color(0xFF1E1E24),
                                        ),
                                      ),
                                      const SizedBox(height: 4),
                                      Text(
                                        item['subtitle'].toString(),
                                        style: const TextStyle(
                                          fontSize: 13,
                                          color: Color(0xFF6E717C),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Column(
                                  crossAxisAlignment: CrossAxisAlignment.end,
                                  children: [
                                    Text(
                                      item['time'].toString(),
                                      style: const TextStyle(
                                        fontSize: 12,
                                        color: Color(0xFF8C8F99),
                                      ),
                                    ),
                                    if (!isRead) ...[
                                      const SizedBox(height: 6),
                                      Container(
                                        width: 7,
                                        height: 7,
                                        decoration: const BoxDecoration(
                                          color: Color(0xFF1565C0),
                                          shape: BoxShape.circle,
                                        ),
                                      ),
                                    ],
                                  ],
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }
}
