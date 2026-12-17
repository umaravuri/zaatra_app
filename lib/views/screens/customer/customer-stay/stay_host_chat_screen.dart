import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/utils/ist_time.dart';
import '../../../../models/stay/stay_quote.dart';
import '../../../../services/api_service.dart';
import '../../../../services/customer_stay_service.dart';
import '../../../../services/event_api_service.dart';
import '../../../../services/host_api_service.dart';
import '../../../../services/ride_socket_service.dart';
import '../../../../models/stay/stay_booking_session.dart';
import '../../../../models/stay/stay_search_query.dart';
import '../customer-event/event_booking_summary_screen.dart';
import '../customer-event/event_request_change_screen.dart';
import 'stay_booking_summary_screen.dart';
import 'stay_request_change_screen.dart';

class StayHostChatScreen extends StatefulWidget {
  final String? bookingId;
  final String? conversationId;
  final String? propertyId;
  final String? propertyTitle;
  final StayBookingSession? session;
  final String moduleType;
  final Map<String, dynamic>? initialDetails;
  final Map<String, dynamic>? bookingPayload;

  const StayHostChatScreen({
    super.key,
    this.bookingId,
    this.conversationId,
    this.propertyId,
    this.propertyTitle,
    this.session,
    this.moduleType = 'stay',
    this.initialDetails,
    this.bookingPayload,
  });

  @override
  State<StayHostChatScreen> createState() => _StayHostChatScreenState();
}

class _StayHostChatScreenState extends State<StayHostChatScreen> {
  final TextEditingController _messageController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  String? _conversationId;
  String? _bookingId;
  String _moduleType = 'stay';
  Timer? _pollTimer;
  Map<String, dynamic>? _request;
  String _offerStatus = 'pending';

  @override
  void initState() {
    super.initState();
    _conversationId = widget.conversationId?.trim();
    _bookingId = widget.bookingId?.trim();
    _moduleType = widget.moduleType.toLowerCase() == 'event' ? 'event' : 'stay';
    if (_conversationId != null && _conversationId!.isNotEmpty) {
      _loadConversation();
    } else if (_bookingId != null && _bookingId!.isNotEmpty) {
      _loadHostChat();
    }
    _initSocket();
    // Only poll when Socket.IO is disconnected so connected clients create zero polling load.
    _pollTimer = Timer.periodic(const Duration(seconds: 10), (_) {
      if (!mounted || RideSocketService.socket?.connected == true) return;
      if (_conversationId != null && _conversationId!.isNotEmpty) {
        _loadConversation();
      } else if (_bookingId != null && _bookingId!.isNotEmpty) {
        _loadHostChat();
      }
    });
  }

  Future<void> _initSocket() async {
    final cid = _conversationId;
    if (cid != null && cid.isNotEmpty) {
      await RideSocketService.joinConversation(cid);
    } else {
      await RideSocketService.ensureConnected();
    }
    if (!mounted) return;
    RideSocketService.socket?.off('chat:new_message', _onSocketUpdate);
    RideSocketService.socket?.off('chat:offer_updated', _onSocketUpdate);
    RideSocketService.socket?.off('connect', _onSocketUpdate);
    RideSocketService.socket?.on('chat:new_message', _onSocketUpdate);
    RideSocketService.socket?.on('chat:offer_updated', _onSocketUpdate);
    RideSocketService.socket?.on('connect', _onSocketUpdate);
  }

  void _onSocketUpdate(dynamic data) {
    if (!mounted) return;
    if (data is Map) {
      final cid = (data['conversationId'] ?? '').toString().trim();
      if (cid.isNotEmpty && _conversationId != null && cid != _conversationId) return;
    }
    _loadConversation();
  }

  Future<void> _loadConversation() async {
    final cid = _conversationId;
    if (cid == null || cid.isEmpty) return;
    final res = await HostApiService.getCustomerConversation(cid);
    if (!mounted || res['success'] != true) return;
    final conv = res['conversation'] is Map ? Map<String, dynamic>.from(res['conversation'] as Map) : null;
    if (conv == null) return;
    final rawMsgs = conv['messages'];
    final convBookingId = (conv['bookingId'] ?? '').toString().trim();
    final convModule = (conv['moduleType'] ?? _moduleType).toString().toLowerCase();
    final parsedRequest = conv['request'] is Map ? Map<String, dynamic>.from(conv['request'] as Map) : null;
    final rawStatus = (parsedRequest?['status'] ?? conv['activeOfferStatus'] ?? 'pending').toString();
    final hasLocalOffer = widget.session != null || widget.initialDetails != null;
    setState(() {
      if (convBookingId.isNotEmpty) _bookingId = convBookingId;
      if (convModule == 'event' || convModule == 'stay') _moduleType = convModule;
      _request = parsedRequest;
      _offerStatus = (parsedRequest == null && rawStatus == 'none' && hasLocalOffer)
          ? 'pending'
          : rawStatus;
      if (rawMsgs is List) {
        _messages
          ..clear()
          ..addAll(rawMsgs.whereType<Map>().map((m) {
            final map = Map<String, dynamic>.from(m);
            map['isMe'] = (map['from'] ?? map['sender']) == 'customer';
            return map;
          }));
      }
    });
  }

  Future<void> _loadHostChat() async {
    if (_bookingId == null || _bookingId!.isEmpty) return;
    final res = await CustomerStayService.getHostChat(_bookingId!);
    if (!mounted || res['success'] != true) return;
    final rawMsgs = res['messages'];
    if (rawMsgs is List) {
      setState(() {
        _messages
          ..clear()
          ..addAll(rawMsgs.whereType<Map>().map((m) => Map<String, dynamic>.from(m)));
      });
    }
  }

  final List<Map<String, dynamic>> _messages = [];

  Future<String?> _startPropertyConversation(String initialMessage) async {
    final pid = widget.propertyId?.trim() ?? '';
    if (pid.isEmpty) return null;
    final terms = _fallbackTerms();
    final rawPrice = num.tryParse('${terms['price'] ?? 0}') ?? 0;
    final rawTaxes = num.tryParse('${terms['taxes'] ?? 0}') ?? 0;
    final details = Map<String, dynamic>.from(terms)
      ..remove('price')
      ..remove('taxes')
      ..remove('amount')
      ..remove('moduleType')
      ..remove('note');

    String customerName = '';
    String customerPhone = '';
    try {
      final prefs = await SharedPreferences.getInstance();
      customerPhone = (prefs.getString('currentPhone') ?? '').trim();
      final rawProfile = prefs.getString('userProfile');
      if (rawProfile != null && rawProfile.isNotEmpty) {
        final decoded = jsonDecode(rawProfile);
        if (decoded is Map) {
          customerName = (decoded['name'] ?? decoded['fullName'] ?? '').toString().trim();
        }
      }
      if (customerName.isEmpty) {
        customerName = (prefs.getString('userName') ?? prefs.getString('fullName') ?? '').trim();
      }
    } catch (_) {}

    final body = <String, dynamic>{
      'message': initialMessage,
      'moduleType': _moduleType,
      if (customerName.isNotEmpty) 'customerName': customerName,
      if (customerPhone.isNotEmpty) 'customerPhone': customerPhone,
      if (rawPrice > 0) ...{
        'price': rawPrice,
        'taxes': rawTaxes,
        'details': details,
      },
    };
    final res = await ApiService.post(
      '/properties/${Uri.encodeComponent(pid)}/message-host',
      body,
    );
    final newConvId = (res['conversationId'] ?? '').toString().trim();
    if (newConvId.isNotEmpty) {
      _conversationId = newConvId;
      await _initSocket();
    } else if (mounted && res['success'] != true) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(res['message']?.toString() ?? 'Failed to send message.')),
      );
    }
    return newConvId.isNotEmpty ? newConvId : null;
  }

  Future<void> _sendMessage() async {
    final text = _messageController.text.trim();
    if (text.isEmpty) return;

    setState(() {
      _messages.add({
        'isMe': true,
        'sender': 'customer',
        'text': text,
        'messageType': 'text',
        'formattedTime': 'Now',
        'time': 'Now',
      });
      _messageController.clear();
    });

    if (_conversationId != null && _conversationId!.isNotEmpty) {
      final res = await HostApiService.sendCustomerMessage(
        conversationId: _conversationId!,
        text: text,
      );
      if (mounted && res['success'] != true) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(res['message']?.toString() ?? 'Failed to send message.')),
        );
      } else {
        await _loadConversation();
      }
    } else if (_bookingId != null && _bookingId!.isNotEmpty) {
      final res = await CustomerStayService.sendHostChatMessage(_bookingId!, text);
      if (mounted && res['success'] != true) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(res['message']?.toString() ?? 'Failed to send message.')),
        );
      } else {
        await _loadHostChat();
      }
    } else if (widget.propertyId != null && widget.propertyId!.trim().isNotEmpty) {
      final newId = await _startPropertyConversation(text);
      if (newId != null) {
        await _loadConversation();
      }
    }

    Future.delayed(const Duration(milliseconds: 100), () {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 250),
          curve: Curves.easeOut,
        );
      }
    });
  }

  @override
  void dispose() {
    _pollTimer?.cancel();
    RideSocketService.socket?.off('chat:new_message', _onSocketUpdate);
    RideSocketService.socket?.off('chat:offer_updated', _onSocketUpdate);
    RideSocketService.socket?.off('connect', _onSocketUpdate);
    if (_conversationId != null && _conversationId!.isNotEmpty) {
      RideSocketService.leaveConversation(_conversationId!);
    }
    _messageController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {

    return Scaffold(
      backgroundColor: const Color(0xFFF8F7FC),
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.white, size: 22),
          onPressed: () => Navigator.pop(context),
        ),
        title: Row(
          children: [
            Container(
              width: 38,
              height: 38,
              decoration: const BoxDecoration(
                shape: BoxShape.circle,
                image: DecorationImage(
                  image: AssetImage('assets/images/image 27.png'),
                  fit: BoxFit.cover,
                ),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    widget.propertyTitle ?? 'Host',
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const Text(
                    'Online • Host',
                    style: TextStyle(
                      fontSize: 11,
                      color: Colors.white70,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        backgroundColor: AppColors.primary,
        elevation: 0,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(bottom: Radius.circular(20)),
        ),
      ),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: ListView(
                controller: _scrollController,
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
                children: [
                  // Timestamp label
                  Center(
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                      margin: const EdgeInsets.only(bottom: 16),
                      decoration: BoxDecoration(
                        color: Colors.grey.shade200,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Text(
                        'Today',
                        style: TextStyle(fontSize: 11, color: AppColors.textSecondary),
                      ),
                    ),
                  ),

                  // Initial Offer Card when no inline offer_card messages exist yet
                  if (!_messages.any(_isOfferMessage) &&
                      (_request != null ||
                          widget.session != null ||
                          widget.initialDetails != null ||
                          (_bookingId != null && _bookingId!.isNotEmpty)))
                    Align(
                      alignment: Alignment.centerLeft,
                      child: _buildInitialOfferCard(context),
                    ),

                  // Chat Message Bubbles & Inline Offer Cards
                  ...List.generate(_messages.length, (i) {
                    final msg = _messages[i];
                    if (_isOfferMessage(msg)) {
                      final latestOfferIdx = _messages.lastIndexWhere(_isOfferMessage);
                      return _buildOfferCardFromMessage(msg, isLatest: i == latestOfferIdx);
                    }
                    final isMe = msg['isMe'] == true;
                    final text = (msg['text'] ?? '').toString();
                    final time = formatIstTime(msg['formattedTime'] ?? msg['time'] ?? msg['timestamp']);

                    return Align(
                      alignment: isMe ? Alignment.centerRight : Alignment.centerLeft,
                      child: Container(
                        margin: const EdgeInsets.only(bottom: 12),
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                        constraints: BoxConstraints(
                          maxWidth: MediaQuery.of(context).size.width * 0.75,
                        ),
                        decoration: BoxDecoration(
                          color: isMe ? AppColors.primary : Colors.white,
                          borderRadius: BorderRadius.only(
                            topLeft: const Radius.circular(16),
                            topRight: const Radius.circular(16),
                            bottomLeft: isMe ? const Radius.circular(16) : Radius.zero,
                            bottomRight: isMe ? Radius.zero : const Radius.circular(16),
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.04),
                              blurRadius: 6,
                              offset: const Offset(0, 2),
                            ),
                          ],
                        ),
                        child: Column(
                          crossAxisAlignment:
                              isMe ? CrossAxisAlignment.end : CrossAxisAlignment.start,
                          children: [
                            Text(
                              text,
                              style: TextStyle(
                                fontSize: 14,
                                color: isMe ? Colors.white : AppColors.textPrimary,
                                height: 1.35,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              time,
                              style: TextStyle(
                                fontSize: 10,
                                color: isMe ? Colors.white70 : AppColors.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  }),

                  const SizedBox(height: 8),
                ],
              ),
            ),

            // Message Input Bar
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              decoration: BoxDecoration(
                color: Colors.white,
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.05),
                    blurRadius: 10,
                    offset: const Offset(0, -4),
                  ),
                ],
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF3EDF7),
                        borderRadius: BorderRadius.circular(24),
                      ),
                      child: TextField(
                        controller: _messageController,
                        decoration: const InputDecoration(
                          hintText: 'Type a message....',
                          hintStyle: TextStyle(fontSize: 14, color: AppColors.textSecondary),
                          border: InputBorder.none,
                          isDense: true,
                          contentPadding: EdgeInsets.symmetric(vertical: 12),
                        ),
                        onSubmitted: (_) => _sendMessage(),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  GestureDetector(
                    onTap: _sendMessage,
                    child: Container(
                      width: 44,
                      height: 44,
                      decoration: const BoxDecoration(
                        color: AppColors.primary,
                        shape: BoxShape.circle,
                      ),
                      child: const Center(
                        child: Icon(Icons.send_rounded, color: Colors.white, size: 20),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  static bool _isOfferMessage(Map<String, dynamic> msg) {
    final t = (msg['messageType'] ?? '').toString();
    return t == 'offer_card' || t == 'proposal_card';
  }

  static String _prettyLabel(String key) {
    const labels = <String, String>{
      'checkIn': 'Check In',
      'checkOut': 'Check Out',
      'roomType': 'Room Type',
      'rooms': 'Rooms',
      'adults': 'Adults',
      'children': 'Children',
      'eventType': 'Event',
      'event': 'Event',
      'date': 'Date',
      'time': 'Time',
      'hall': 'Hall',
      'guests': 'Guests',
      'vegPlates': 'Veg plate',
      'nonVegPlates': 'Non veg plate',
      'acRooms': 'AC rooms',
      'deluxeRooms': 'Deluxe rooms',
    };
    return labels[key] ?? key;
  }

  Map<String, dynamic> _fallbackTerms() {
    final session = widget.session;
    final reqDetails = _request?['details'] is Map
        ? Map<String, dynamic>.from(_request!['details'] as Map)
        : <String, dynamic>{};
    return <String, dynamic>{
      if (widget.initialDetails != null) ...widget.initialDetails!,
      if (session != null) ...{
        'checkIn': session.query.checkIn?.toIso8601String().split('T').first ?? '',
        'checkOut': session.query.checkOut?.toIso8601String().split('T').first ?? '',
        if (session.selectedUnits.isNotEmpty)
          'roomType': session.selectedUnits.first.unitName ?? '',
        'rooms': session.totalRooms > 0 ? session.totalRooms : session.query.rooms,
        'adults': session.query.adults,
        'children': session.query.children,
        if (session.quote != null) ...{
          'price': session.quote!.totalAmount,
          'taxes': session.quote!.taxesAndCharges,
        },
      },
      ...reqDetails,
      if (_request?['price'] != null) 'price': _request!['price'],
      if (_request?['taxes'] != null) 'taxes': _request!['taxes'],
    };
  }

  Widget _buildInitialOfferCard(BuildContext context) {
    final terms = _fallbackTerms();
    final price = terms['price'] ?? _request?['amount'] ?? _request?['totalAmount'];
    final taxes = terms['taxes'] ?? 0;
    final details = Map<String, dynamic>.from(terms)
      ..remove('price')
      ..remove('taxes')
      ..remove('amount')
      ..remove('moduleType')
      ..remove('note');

    return _buildOfferCardShell(
      context: context,
      title: _moduleType == 'event' ? 'Event Offer Proposal' : 'Offer Proposal',
      status: _offerStatus,
      details: details,
      price: price,
      taxes: taxes,
      note: (_request?['note'] ?? '').toString(),
      time: '',
      isLatest: true,
      isFromHost: true,
      termsForEdit: terms,
    );
  }

  Widget _buildOfferCardFromMessage(Map<String, dynamic> msg, {required bool isLatest}) {
    final pd = msg['proposalData'] is Map
        ? Map<String, dynamic>.from(msg['proposalData'] as Map)
        : <String, dynamic>{};
    final details = pd['details'] is Map
        ? Map<String, dynamic>.from(pd['details'] as Map)
        : <String, dynamic>{};
    final price = pd['price'] ?? pd['proposedAmount'] ?? _request?['price'];
    final taxes = pd['taxes'] ?? pd['proposedTaxAmount'] ?? _request?['taxes'] ?? 0;
    final note = (pd['note'] ?? '').toString().trim();
    final status = (msg['offerStatus'] ?? (isLatest ? _offerStatus : 'countered'))
        .toString()
        .toLowerCase();
    final isFromHost = (msg['from'] ?? msg['sender']) == 'host';
    final time = formatIstTime(msg['formattedTime'] ?? msg['time'] ?? msg['timestamp']);

    return Align(
      alignment: isFromHost ? Alignment.centerLeft : Alignment.centerRight,
      child: _buildOfferCardShell(
        context: context,
        title: isFromHost ? 'Host Counter-Offer Proposal' : 'Your Offer Request',
        status: status,
        details: details,
        price: price,
        taxes: taxes,
        note: note,
        time: time,
        isLatest: isLatest,
        isFromHost: isFromHost,
        termsForEdit: {
          ...details,
          if (price != null) 'price': price,
          'taxes': taxes,
        },
      ),
    );
  }

  Widget _buildOfferCardShell({
    required BuildContext context,
    required String title,
    required String status,
    required Map<String, dynamic> details,
    required dynamic price,
    required dynamic taxes,
    required String note,
    required String time,
    required bool isLatest,
    required bool isFromHost,
    required Map<String, dynamic> termsForEdit,
  }) {
    final normalizedStatus = status.toLowerCase();
    final Color badgeBg;
    final Color badgeFg;
    final String badgeText;
    switch (normalizedStatus) {
      case 'accepted':
        badgeBg = const Color(0xFFE7F7EE);
        badgeFg = const Color(0xFF157F3D);
        badgeText = 'Accepted';
        break;
      case 'declined':
        badgeBg = const Color(0xFFFDECEC);
        badgeFg = const Color(0xFFB42318);
        badgeText = 'Declined';
        break;
      case 'countered':
        badgeBg = const Color(0xFFF2F2F5);
        badgeFg = const Color(0xFF666675);
        badgeText = 'Countered';
        break;
      case 'expired':
        badgeBg = const Color(0xFFFFF4E5);
        badgeFg = const Color(0xFFB54708);
        badgeText = 'Expired';
        break;
      default:
        badgeBg = AppColors.primary.withValues(alpha: 0.12);
        badgeFg = AppColors.primary;
        badgeText = 'Pending';
    }

    final showActions = isLatest && normalizedStatus == 'pending';
    final showRestart = isLatest && normalizedStatus == 'expired';

    return Container(
      margin: const EdgeInsets.only(top: 6, bottom: 16),
      padding: const EdgeInsets.all(16),
      constraints: BoxConstraints(maxWidth: MediaQuery.of(context).size.width * 0.9),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: normalizedStatus == 'pending'
              ? AppColors.primary.withValues(alpha: 0.35)
              : const Color(0xFFE5E4ED),
          width: normalizedStatus == 'pending' ? 1.3 : 1,
        ),
        boxShadow: [
          BoxShadow(
            color: AppColors.primary.withValues(alpha: 0.06),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                Icons.local_offer_rounded,
                color: normalizedStatus == 'countered' ? Colors.black45 : AppColors.primary,
                size: 18,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  title,
                  style: TextStyle(
                    fontSize: 14.5,
                    fontWeight: FontWeight.bold,
                    color: normalizedStatus == 'countered' ? Colors.black54 : AppColors.primary,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: badgeBg,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  badgeText,
                  style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: badgeFg),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          const Divider(height: 1, color: Color(0xFFEFEBF6)),
          const SizedBox(height: 12),
          for (final entry in details.entries)
            if ('${entry.value}'.trim().isNotEmpty && entry.key != 'note') ...[
              _buildProposalRow(_prettyLabel(entry.key), '${entry.value}'),
              const SizedBox(height: 6),
            ],
          if (note.isNotEmpty) ...[
            _buildProposalRow('Note', note),
            const SizedBox(height: 6),
          ],
          const SizedBox(height: 4),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: const Color(0xFFF3EDF7),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Offered Special Rate:',
                  style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.textSecondary),
                ),
                Flexible(
                  child: Text(
                    taxes != null && num.tryParse('$taxes') != null && num.parse('$taxes') > 0
                        ? '₹ ${price ?? '—'} + ₹$taxes taxes'
                        : '₹ ${price ?? '—'} Total',
                    style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: AppColors.primary),
                  ),
                ),
              ],
            ),
          ),
          if (time.isNotEmpty) ...[
            const SizedBox(height: 6),
            Align(
              alignment: Alignment.centerRight,
              child: Text(time, style: const TextStyle(fontSize: 10, color: AppColors.textSecondary)),
            ),
          ],
          if (showRestart) ...[
            const SizedBox(height: 14),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: (_conversationId == null || _conversationId!.isEmpty)
                    ? null
                    : _handleRestartOffer,
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  elevation: 0,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                  padding: const EdgeInsets.symmetric(vertical: 12),
                ),
                child: const Text(
                  'Restart Request',
                  style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: Colors.white),
                ),
              ),
            ),
          ] else if (showActions) ...[
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => _handleRequestChanges(termsForEdit),
                    style: OutlinedButton.styleFrom(
                      side: const BorderSide(color: AppColors.primary),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                      padding: const EdgeInsets.symmetric(vertical: 12),
                    ),
                    child: const Text(
                      'Request Changes',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.bold,
                        color: AppColors.primary,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: ElevatedButton(
                    onPressed: () => _handleAcceptAndContinue(termsForEdit),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      elevation: 0,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                      padding: const EdgeInsets.symmetric(vertical: 12),
                    ),
                    child: const Text(
                      'Accept & Continue',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Future<void> _handleRestartOffer() async {
    final cid = _conversationId;
    if (cid == null || cid.isEmpty) return;
    final res = await HostApiService.restartCustomerOffer(cid);
    if (!mounted) return;
    if (res['success'] == true) {
      await _loadConversation();
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(res['message']?.toString() ?? 'Could not restart offer')),
      );
    }
  }

  Future<void> _handleRequestChanges(Map<String, dynamic> initialTerms) async {
    final result = await Navigator.push<Map<String, dynamic>>(
      context,
      MaterialPageRoute(
        builder: (_) => _moduleType == 'event'
            ? EventRequestChangeScreen(initialTerms: initialTerms)
            : StayRequestChangeScreen(initialTerms: initialTerms),
      ),
    );
    if (result == null || !mounted) return;

    final note = (result['note'] ?? '').toString().trim();
    final price = (result['price'] as num?) ?? 0;
    final taxes = (result['taxes'] as num?) ?? 0;
    final cleanDetails = Map<String, dynamic>.from(result)
      ..remove('moduleType')
      ..remove('price')
      ..remove('taxes')
      ..remove('note');

    if ((_conversationId == null || _conversationId!.isEmpty) &&
        widget.propertyId != null &&
        widget.propertyId!.trim().isNotEmpty) {
      final summaryText = note.isNotEmpty
          ? note
          : 'Customer sent a ${_moduleType == 'event' ? 'event' : 'stay'} offer request (₹$price)';
      await _startPropertyConversation(summaryText);
    }

    if (_conversationId != null && _conversationId!.isNotEmpty) {
      final res = await HostApiService.requestCustomerChange(
        conversationId: _conversationId!,
        moduleType: (result['moduleType'] ?? _moduleType).toString(),
        details: cleanDetails,
        price: price,
        taxes: taxes,
        note: note.isNotEmpty ? note : null,
      );
      if (!mounted) return;
      if (res['success'] == true) {
        await _loadConversation();
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(res['message']?.toString() ?? 'Could not request changes')),
        );
      }
    } else if (_bookingId != null && _bookingId!.isNotEmpty) {
      final res = await CustomerStayService.requestBookingChange(_bookingId!, result);
      if (!mounted) return;
      if (res['success'] == true) {
        await _loadHostChat();
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(res['message']?.toString() ?? 'Could not request changes')),
        );
      }
    }
  }

  Future<void> _handleAcceptAndContinue(Map<String, dynamic> acceptedTerms) async {
    if (_conversationId != null && _conversationId!.isNotEmpty) {
      final res = await HostApiService.acceptCustomerOffer(_conversationId!);
      if (!mounted) return;
      if (res['success'] != true) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(res['message']?.toString() ?? 'Could not accept offer.')),
        );
        return;
      }
      final newBookingId = (res['bookingId'] ?? '').toString().trim();
      if (newBookingId.isNotEmpty) _bookingId = newBookingId;
    } else if (_bookingId != null && _bookingId!.isNotEmpty && _moduleType != 'event') {
      final res = await CustomerStayService.acceptHostProposal(_bookingId!);
      if (!mounted) return;
      if (res['success'] != true) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(res['message']?.toString() ?? 'Could not accept proposal.')),
        );
        return;
      }
    }
    if (!mounted) return;
    if (_moduleType == 'event') {
      if ((_bookingId == null || _bookingId!.isEmpty) &&
          widget.bookingPayload != null) {
        try {
          final payload = Map<String, dynamic>.from(widget.bookingPayload!);
          if (acceptedTerms['eventType'] != null) {
            payload['eventType'] = acceptedTerms['eventType'];
          }
          if (acceptedTerms['date'] != null &&
              acceptedTerms['date'].toString().isNotEmpty) {
            payload['eventDate'] = acceptedTerms['date'];
          }
          final g = int.tryParse('${acceptedTerms['guests'] ?? ''}');
          if (g != null && g > 0) payload['guests'] = g;
          final res = await EventApiService.createEventBooking(payload);
          if (!mounted) return;
          final createdId = (res['bookingId'] ?? '').toString().trim();
          if (createdId.isNotEmpty) {
            _bookingId = createdId;
          } else {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(
                  res['message']?.toString() ?? 'Could not create event booking.',
                ),
              ),
            );
            return;
          }
        } catch (e) {
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text(e.toString().replaceFirst('Exception: ', ''))),
            );
          }
          return;
        }
      }
      if (_bookingId != null && _bookingId!.isNotEmpty) {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => EventBookingSummaryScreen(bookingId: _bookingId!),
          ),
        );
        return;
      }
    }

    final baseSession = widget.session ??
        StayBookingSession(
          propertyId: widget.propertyId ?? '',
          propertyTitle: widget.propertyTitle ?? '',
          query: const StaySearchQuery(),
        );
    final negPrice = num.tryParse('${acceptedTerms['price'] ?? ''}');
    final negTaxes = num.tryParse('${acceptedTerms['taxes'] ?? 0}') ?? 0;
    final negCheckIn = DateTime.tryParse('${acceptedTerms['checkIn'] ?? ''}');
    final negCheckOut = DateTime.tryParse('${acceptedTerms['checkOut'] ?? ''}');
    final negRooms = int.tryParse('${acceptedTerms['rooms'] ?? ''}');
    final negAdults = int.tryParse('${acceptedTerms['adults'] ?? ''}');
    final negChildren = int.tryParse('${acceptedTerms['children'] ?? ''}');

    final updatedQuery = baseSession.query.copyWith(
      checkIn: negCheckIn ?? baseSession.query.checkIn,
      checkOut: negCheckOut ?? baseSession.query.checkOut,
      rooms: negRooms ?? baseSession.query.rooms,
      adults: negAdults ?? baseSession.query.adults,
      children: negChildren ?? baseSession.query.children,
    );

    final updatedQuote = negPrice != null && negPrice > 0
        ? StayQuote(
            nights: baseSession.quote?.nights,
            checkIn: updatedQuery.checkIn,
            checkOut: updatedQuery.checkOut,
            rooms: updatedQuery.rooms,
            selectedUnits: baseSession.selectedUnits,
            roomPriceTotal: negPrice,
            taxesAndCharges: negTaxes,
            subtotal: negPrice,
            totalAmount: negPrice + negTaxes,
          )
        : baseSession.quote;

    final updatedSession = baseSession.copyWith(
      query: updatedQuery,
      quote: updatedQuote,
    );

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => StayBookingSummaryScreen(session: updatedSession),
      ),
    );
  }

  Widget _buildProposalRow(String label, String value) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 90,
          child: Text(
            label,
            style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
          ),
        ),
        const Text(': ', style: TextStyle(fontSize: 12, color: AppColors.textSecondary)),
        Expanded(
          child: Text(
            value,
            style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: AppColors.textPrimary),
          ),
        ),
      ],
    );
  }
}
