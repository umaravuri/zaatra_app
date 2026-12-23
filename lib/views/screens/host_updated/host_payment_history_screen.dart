import 'package:flutter/material.dart';

import '../../../models/host_booking_model.dart';
import '../../../services/host_api_service.dart';
import 'host_booking_details_screen.dart';
import 'host_bookings_list_screen.dart' show formatInr;
import 'widgets/host_components.dart';

const _purple = Color(0xFF5E42C2);
const _ink = Color(0xFF1E1E24);
const _grey = Color(0xFF757585);
const _border = Color(0xFFE5E4ED);

/// Shared label and badge colors for payment record/booking statuses.
(String, Color, Color) paymentStatusStyle(String status) {
  return switch (status.toLowerCase()) {
    'paid' || 'success' || 'completed' =>
      ('Paid', const Color(0xFFE7F7EE), const Color(0xFF157F3D)),
    'partially_paid' =>
      ('Partially Paid', const Color(0xFFEEF2FF), const Color(0xFF3730A3)),
    'cash_selected' =>
      ('Cash Selected', const Color(0xFFFEF3C7), const Color(0xFFB45309)),
    'failed' => ('Failed', const Color(0xFFFDECEC), const Color(0xFFB42318)),
    'cancelled' =>
      ('Cancelled', const Color(0xFFF3F4F6), const Color(0xFF6B7280)),
    'pending' =>
      ('Pending', const Color(0xFFFFF7ED), const Color(0xFFC2410C)),
    _ => ('Unpaid', const Color(0xFFF3F4F6), const Color(0xFF4B5563)),
  };
}

/// Host Payment History screen — shows all payment requests and completed
/// transactions across bookings (or filtered to a single [bookingId]).
class HostPaymentHistoryScreen extends StatefulWidget {
  const HostPaymentHistoryScreen({super.key, this.bookingId});

  final String? bookingId;

  @override
  State<HostPaymentHistoryScreen> createState() =>
      _HostPaymentHistoryScreenState();
}

class _HostPaymentHistoryScreenState extends State<HostPaymentHistoryScreen> {
  static const _filters = [
    ('all', 'All'),
    ('paid', 'Paid'),
    ('pending', 'Pending'),
    ('cash_selected', 'Cash'),
  ];

  String _filter = 'all';
  bool _loading = true;
  String? _error;
  List<HostPaymentRecord> _items = [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    final res = await HostApiService.getPaymentHistory(
      status: _filter,
      bookingId: widget.bookingId,
    );
    if (!mounted) return;
    if (res['success'] == true && res['payments'] is List) {
      final raw = res['payments'] as List;
      _items = raw
          .map((e) => e is HostPaymentRecord
              ? e
              : HostPaymentRecord.fromMap(Map<String, dynamic>.from(e as Map)))
          .toList();
    } else {
      _error = res['message']?.toString() ?? 'Could not load payment history';
    }
    setState(() => _loading = false);
  }

  double get _totalPaid => _items
      .where((e) => e.isPaid)
      .fold<double>(0, (sum, e) => sum + e.amount);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Column(
          children: [
            HostTopBar(
              title: 'Payment History',
              onBack: () => Navigator.pop(context),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: const Color(0xFFF4F0FD),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Total Received',
                          style: TextStyle(fontSize: 12, color: _grey),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '₹ ${formatInr(_totalPaid)}',
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w700,
                            color: _purple,
                          ),
                        ),
                      ],
                    ),
                    Text(
                      '${_items.length} ${_items.length == 1 ? 'record' : 'records'}',
                      style: const TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                        color: _ink,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            SizedBox(
              height: 36,
              child: ListView.separated(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                scrollDirection: Axis.horizontal,
                itemCount: _filters.length,
                separatorBuilder: (_, __) => const SizedBox(width: 8),
                itemBuilder: (_, i) {
                  final f = _filters[i];
                  final selected = _filter == f.$1;
                  return ChoiceChip(
                    label: Text(
                      f.$2,
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                        color: selected ? Colors.white : _ink,
                      ),
                    ),
                    selected: selected,
                    selectedColor: _purple,
                    backgroundColor: const Color(0xFFF5F4FA),
                    onSelected: (_) {
                      if (_filter == f.$1) return;
                      setState(() => _filter = f.$1);
                      _load();
                    },
                  );
                },
              ),
            ),
            const SizedBox(height: 12),
            Expanded(
              child: _loading
                  ? const Center(child: CircularProgressIndicator(color: _purple))
                  : _error != null
                      ? Center(
                          child: Padding(
                            padding: const EdgeInsets.all(24),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(_error!,
                                    textAlign: TextAlign.center,
                                    style: const TextStyle(color: _grey)),
                                const SizedBox(height: 12),
                                OutlinedButton(
                                    onPressed: _load, child: const Text('Retry')),
                              ],
                            ),
                          ),
                        )
                      : _items.isEmpty
                          ? const Center(
                              child: Text(
                                'No payments found',
                                style: TextStyle(fontSize: 14, color: _grey),
                              ),
                            )
                          : RefreshIndicator(
                              onRefresh: _load,
                              child: ListView.separated(
                                padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                                itemCount: _items.length,
                                separatorBuilder: (_, __) =>
                                    const SizedBox(height: 10),
                                itemBuilder: (_, i) => _card(_items[i]),
                              ),
                            ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _card(HostPaymentRecord r) {
    final (label, bg, fg) = paymentStatusStyle(r.status);
    final kindLabel = r.kind.isEmpty
        ? 'Payment'
        : '${r.kind[0].toUpperCase()}${r.kind.substring(1)}';
    final dateText = r.paidAt.isNotEmpty ? r.paidAt : r.requestedAt;

    return InkWell(
      onTap: r.bookingId.isNotEmpty
          ? () async {
              await Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => HostBookingDetailsScreen(bookingId: r.bookingId),
                ),
              );
              if (mounted) _load();
            }
          : null,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: _border),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Text(
                    r.propertyName.isNotEmpty
                        ? r.propertyName
                        : (r.bookingId.isNotEmpty ? 'Booking #${r.bookingId}' : 'Payment'),
                    style: const TextStyle(
                      fontSize: 14.5,
                      fontWeight: FontWeight.w700,
                      color: _ink,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
                  decoration: BoxDecoration(
                    color: bg,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    label,
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: fg,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  '$kindLabel • ₹ ${formatInr(r.amount)}',
                  style: const TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w600,
                    color: _purple,
                  ),
                ),
                if (r.method.isNotEmpty)
                  Text(r.method, style: const TextStyle(fontSize: 12, color: _grey)),
              ],
            ),
            if (r.customerName.isNotEmpty || r.bookingId.isNotEmpty) ...[
              const SizedBox(height: 4),
              Text(
                [
                  if (r.customerName.isNotEmpty) r.customerName,
                  if (r.bookingId.isNotEmpty) 'ID: ${r.bookingId}',
                ].join(' • '),
                style: const TextStyle(fontSize: 12, color: _grey),
              ),
            ],
            if (r.transactionId.isNotEmpty) ...[
              const SizedBox(height: 2),
              Text(
                'Txn: ${r.transactionId}',
                style: const TextStyle(fontSize: 11.5, color: _grey),
              ),
            ],
            if (dateText.isNotEmpty) ...[
              const SizedBox(height: 2),
              Text(dateText, style: const TextStyle(fontSize: 11, color: _grey)),
            ],
          ],
        ),
      ),
    );
  }
}
