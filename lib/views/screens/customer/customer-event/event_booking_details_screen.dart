// Figma: 1:2764 (Event booking details + Message box)
import 'dart:async';
import 'package:flutter/material.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../models/event_models.dart';
import '../../../../services/event_api_service.dart';
import '../../../widgets/custom_button.dart';
import 'event_booking_summary_screen.dart';
import 'event_request_change_screen.dart';

/// Screen 6 (Booking Details - Pending Host Approval) & Screen 7 (Message Box).
class EventBookingDetailsScreen extends StatefulWidget {
  final String bookingId;

  const EventBookingDetailsScreen({super.key, required this.bookingId});

  @override
  State<EventBookingDetailsScreen> createState() =>
      _EventBookingDetailsScreenState();
}

class _EventBookingDetailsScreenState extends State<EventBookingDetailsScreen> {
  EventBookingDetailsModel? _details;
  List<EventChatMessage> _messages = [];
  bool _loading = true;
  String? _error;
  Timer? _pollTimer;
  final _msgCtrl = TextEditingController();
  bool _sending = false;

  @override
  void initState() {
    super.initState();
    _loadAll();
    _pollTimer = Timer.periodic(
      const Duration(seconds: 8),
      (_) => _loadAll(silent: true),
    );
  }

  @override
  void dispose() {
    _pollTimer?.cancel();
    _msgCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadAll({bool silent = false}) async {
    if (!silent) {
      setState(() {
        _loading = true;
        _error = null;
      });
    }
    try {
      final results = await Future.wait([
        EventApiService.getBookingDetails(widget.bookingId),
        EventApiService.getChatHistory(widget.bookingId),
      ]);
      if (!mounted) return;
      setState(() {
        _details = results[0] as EventBookingDetailsModel;
        _messages = results[1] as List<EventChatMessage>;
        _loading = false;
      });
    } catch (e) {
      if (!mounted || silent) return;
      setState(() {
        _error = e.toString().replaceFirst('Exception: ', '');
        _loading = false;
      });
    }
  }

  Future<void> _sendMessage() async {
    final text = _msgCtrl.text.trim();
    if (text.isEmpty || _sending) return;
    setState(() => _sending = true);
    try {
      await EventApiService.sendChatMessage(widget.bookingId, text);
      _msgCtrl.clear();
      await _loadAll(silent: true);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.toString().replaceFirst('Exception: ', ''))),
        );
      }
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  Future<void> _acceptOffer(String? offerMessageId) async {
    try {
      final res = await EventApiService.acceptChatOffer(
        widget.bookingId,
        offerMessageId: offerMessageId,
      );
      if (!mounted) return;
      if (res['success'] == true) {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) =>
                EventBookingSummaryScreen(bookingId: widget.bookingId),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.toString().replaceFirst('Exception: ', ''))),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        title: Text('Booking #${widget.bookingId}',
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: () => _loadAll(),
          ),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _error != null || _details == null
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(_error ?? 'Failed to load booking details',
                            textAlign: TextAlign.center),
                        const SizedBox(height: 12),
                        CustomButton(
                            text: 'Retry', onPressed: () => _loadAll()),
                      ],
                    ),
                  ),
                )
              : _buildBody(_details!),
    );
  }

  Widget _buildBody(EventBookingDetailsModel d) {
    return Column(
      children: [
        Expanded(
          child: RefreshIndicator(
            onRefresh: () => _loadAll(),
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                if (d.statusBannerMessage.isNotEmpty)
                  Container(
                    padding: const EdgeInsets.all(12),
                    margin: const EdgeInsets.only(bottom: 14),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFFF7ED),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: const Color(0xFFFED7AA)),
                    ),
                    child: Text(d.statusBannerMessage,
                        style: const TextStyle(fontSize: 12)),
                  ),
                _summaryCard(d),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () async {
                          final changed = await Navigator.push<Map<String, dynamic>>(
                            context,
                            MaterialPageRoute(
                              builder: (_) => EventRequestChangeScreen(
                                initialTerms: {
                                  ...d.eventSummary,
                                  'price': d.amount,
                                  'taxes': d.taxesAndCharges,
                                },
                              ),
                            ),
                          );
                          if (changed != null) _loadAll();
                        },
                        child: const Text('Request Change'),
                      ),
                    ),
                    if (d.canAcceptAndPay) ...[
                      const SizedBox(width: 12),
                      Expanded(
                        child: CustomButton(
                          text: 'Accept & Pay',
                          onPressed: () => Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => EventBookingSummaryScreen(
                                bookingId: widget.bookingId,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 20),
                const Text('Message Box (Customer ↔ Host)',
                    style:
                        TextStyle(fontSize: 14, fontWeight: FontWeight.w700)),
                const SizedBox(height: 10),
                if (_messages.isEmpty)
                  const Text('No messages yet. Say hello to the host!',
                      style: TextStyle(
                          fontSize: 12, color: AppColors.textSecondary))
                else
                  for (final m in _messages) _chatBubble(m),
              ],
            ),
          ),
        ),
        Container(
          padding: EdgeInsets.fromLTRB(
              12, 8, 12, MediaQuery.of(context).padding.bottom + 8),
          decoration: const BoxDecoration(
            color: Colors.white,
            border: Border(top: BorderSide(color: Color(0xFFEFEDF6))),
          ),
          child: Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _msgCtrl,
                  decoration: InputDecoration(
                    hintText: 'Write a message to host...',
                    contentPadding: const EdgeInsets.symmetric(
                        horizontal: 14, vertical: 10),
                    border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(24)),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              IconButton(
                onPressed: _sending ? null : _sendMessage,
                icon: const Icon(Icons.send, color: AppColors.primary),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _summaryCard(EventBookingDetailsModel d) {
    final propName = (d.property['name'] ?? 'Event Venue').toString();
    final eventDate = (d.eventSummary['date'] ?? '').toString();
    final timeWindow = (d.eventSummary['timeWindow'] ?? '').toString();
    final guests = d.eventSummary['guests']?.toString() ?? '';

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFFFAFAFC),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFEFEDF6)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(propName,
              style:
                  const TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
          const SizedBox(height: 4),
          Text('Status: ${d.approvalStatus}',
              style: const TextStyle(
                  fontSize: 12,
                  color: AppColors.primary,
                  fontWeight: FontWeight.w600)),
          const SizedBox(height: 6),
          Text('$eventDate • $timeWindow • $guests guests',
              style: const TextStyle(
                  fontSize: 12, color: AppColors.textSecondary)),
          const Divider(height: 18),
          Text('Total: ₹${d.amount.toInt()} (50% Advance: ₹${d.advanceAmount.toInt()})',
              style:
                  const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
        ],
      ),
    );
  }

  Widget _chatBubble(EventChatMessage m) {
    final isCustomer = m.sender == 'customer';
    if (m.messageType == 'proposal_card' && m.proposalData != null) {
      final p = m.proposalData!;
      return Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: const Color(0xFFF3EFFB),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppColors.primary),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Host Offer Card',
                style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: AppColors.primary)),
            const SizedBox(height: 4),
            Text('Offered Total: ₹${p['amount'] ?? ''}',
                style: const TextStyle(
                    fontSize: 14, fontWeight: FontWeight.w700)),
            const SizedBox(height: 8),
            CustomButton(
              text: 'Accept & Continue',
              onPressed: () => _acceptOffer(m.messageId),
            ),
          ],
        ),
      );
    }

    return Align(
      alignment: isCustomer ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.only(bottom: 8),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: isCustomer ? AppColors.primary : const Color(0xFFF1F5F9),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              m.text,
              style: TextStyle(
                fontSize: 12,
                color: isCustomer ? Colors.white : AppColors.textPrimary,
              ),
            ),
            if (m.formattedTime.isNotEmpty)
              Text(
                m.formattedTime,
                style: TextStyle(
                  fontSize: 10,
                  color: isCustomer ? Colors.white70 : AppColors.textSecondary,
                ),
              ),
          ],
        ),
      ),
    );
  }
}
