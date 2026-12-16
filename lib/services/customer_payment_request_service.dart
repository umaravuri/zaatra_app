import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../views/screens/customer/customer_collect_advance_screen.dart';
import 'api_service.dart';
import 'auth_service.dart';

class CustomerPaymentRequestService {
  CustomerPaymentRequestService._();
  static final CustomerPaymentRequestService instance = CustomerPaymentRequestService._();
  static final GlobalKey<NavigatorState> navigatorKey = GlobalKey<NavigatorState>();

  final Set<String> _activeOrDismissedRequestIds = <String>{};

  Future<void> checkPendingRequests() async {
    try {
      final res = await ApiService.get('/bookings/payment-requests/pending');
      if (res['success'] == true && res['requests'] is List) {
        for (final item in res['requests'] as List) {
          if (item is Map) {
            await handleIncomingRequest(Map<String, dynamic>.from(item));
            break;
          }
        }
      }
    } catch (_) {}
  }

  Future<void> handleIncomingRequest(Map<String, dynamic> data, {BuildContext? context}) async {
    final requestId = (data['requestId'] ?? data['_id'] ?? data['id'] ?? '').toString();
    final bookingId = (data['bookingId'] ?? '').toString();
    final amount = (data['amount'] is num) ? (data['amount'] as num).toDouble() : double.tryParse('${data['amount']}') ?? 0;
    if (requestId.isEmpty || bookingId.isEmpty || amount <= 0) return;
    if (_activeOrDismissedRequestIds.contains(requestId)) return;

    final user = await AuthService.getCurrentUser();
    final role = '${user?['role'] ?? ''}'.toLowerCase();
    if (role.isNotEmpty && role != 'customer') return;

    final ctx = context ?? navigatorKey.currentContext;
    if (ctx == null || !ctx.mounted) return;

    _activeOrDismissedRequestIds.add(requestId);
    final propertyName = (data['propertyName'] ?? 'Your booking').toString();

    await showDialog<void>(
      context: ctx,
      barrierDismissible: false,
      builder: (dialogCtx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text(
          'Advance Payment Request',
          style: GoogleFonts.poppins(fontSize: 16, fontWeight: FontWeight.w600),
        ),
        content: Text(
          'The host for $propertyName has requested an advance payment of ₹${amount.round()}.',
          style: GoogleFonts.poppins(fontSize: 14),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogCtx),
            child: Text('Later', style: GoogleFonts.poppins(color: const Color(0xFF757585))),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF5E42C2),
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            ),
            onPressed: () {
              Navigator.pop(dialogCtx);
              Navigator.of(ctx).push(
                MaterialPageRoute(
                  builder: (_) => CustomerCollectAdvanceScreen(
                    bookingId: bookingId,
                    requestId: requestId,
                    amount: amount,
                    propertyName: propertyName,
                  ),
                ),
              );
            },
            child: Text('Pay', style: GoogleFonts.poppins(fontWeight: FontWeight.w600)),
          ),
        ],
      ),
    );
  }
}
