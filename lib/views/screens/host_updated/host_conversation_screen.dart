import 'dart:async';

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/utils/ist_time.dart';
import '../../../services/host_api_service.dart';
import '../../../services/ride_socket_service.dart';
import 'host_counter_offer_screen.dart';
import '../../widgets/chat_window_widgets.dart';
import 'widgets/host_form_widgets.dart';

const Color _purple = Color(0xFF5E42C2);

/// Formats a number with Indian digit grouping, e.g. 1234567 -> 12,34,567.
String _inr(num value) {
  final n = value.round().abs();
  final s = n.toString();
  String out;
  if (s.length <= 3) {
    out = s;
  } else {
    var rest = s.substring(0, s.length - 3);
    final parts = <String>[];
    while (rest.length > 2) {
      parts.insert(0, rest.substring(rest.length - 2));
      rest = rest.substring(0, rest.length - 2);
    }
    if (rest.isNotEmpty) parts.insert(0, rest);
    out = '${parts.join(',')},${s.substring(s.length - 3)}';
  }
  return value < 0 ? '-$out' : out;
}

/// Chat with a customer, or a booking request the host can answer.
/// Figma: frame request 7 (node 1:4788)
/// Figma: frame request 8 (node 1:4839)
class HostConversationScreen extends StatefulWidget {
  const HostConversationScreen({super.key, required this.conversationId});

  final String conversationId;

  @override
  State<HostConversationScreen> createState() => _HostConversationScreenState();
}

class _HostConversationScreenState extends State<HostConversationScreen> {
  final TextEditingController _input = TextEditingController();
  final ScrollController _scroll = ScrollController();

  Map<String, dynamic>? _conv;
  bool _loading = true;
  String? _error;
  bool _busy = false;
  bool _changed = false;

  Timer? _timer;
  int _remaining = 0;

  Map<String, dynamic>? get _request => _conv?['request'] as Map<String, dynamic>?;

  bool get _isOpen {
    final s = _request?['status'];
    return s == 'pending' || s == 'countered';
  }

  Timer? _pollTimer;

  @override
  void initState() {
    super.initState();
    _load();
    _initSocket();
    // Only poll when Socket.IO is disconnected so connected clients create zero polling load.
    _pollTimer = Timer.periodic(
      const Duration(seconds: 10),
      (_) {
        if (RideSocketService.socket?.connected != true) {
          _load(silent: true);
        }
      },
    );
  }

  Future<void> _initSocket() async {
    await RideSocketService.joinConversation(widget.conversationId);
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
      final cid = (data['conversationId'] ?? '').toString();
      if (cid.isNotEmpty && cid != widget.conversationId) return;
    }
    _load(silent: true);
  }

  @override
  void dispose() {
    RideSocketService.socket?.off('chat:new_message', _onSocketUpdate);
    RideSocketService.socket?.off('chat:offer_updated', _onSocketUpdate);
    RideSocketService.socket?.off('connect', _onSocketUpdate);
    RideSocketService.leaveConversation(widget.conversationId);
    _pollTimer?.cancel();
    _timer?.cancel();
    _input.dispose();
    _scroll.dispose();
    super.dispose();
  }

  Map<String, dynamic> _toMap(Object? c) => Map<String, dynamic>.from(c as Map);

  int _lastMessageCount = 0;

  Future<void> _load({bool silent = false}) async {
    if (!silent) {
      setState(() {
        _loading = true;
        _error = null;
      });
    }
    final res = await HostApiService.getConversation(widget.conversationId);
    if (!mounted) return;
    if (res['success'] == true) {
      final conv = _toMap(res['conversation']);
      final msgCount = (conv['messages'] as List?)?.length ?? 0;
      final shouldScroll = !silent || msgCount != _lastMessageCount;
      _lastMessageCount = msgCount;
      _applyConversation(
        conv,
        resetTimer: !silent || _timer == null,
        scrollToBottom: shouldScroll,
      );
      if (!silent) {
        setState(() => _loading = false);
      } else {
        setState(() {});
      }
    } else if (!silent) {
      setState(() {
        _loading = false;
        _error = res['message']?.toString() ?? 'Could not load conversation';
      });
    }
  }

  void _applyConversation(
    Map<String, dynamic> conv, {
    bool resetTimer = false,
    bool scrollToBottom = true,
  }) {
    _conv = conv;
    if (resetTimer) {
      _remaining = (_request?['expiresInSeconds'] as num?)?.toInt() ?? 0;
      _startTimer();
    }
    if (scrollToBottom) _scrollToEnd();
  }

  void _startTimer() {
    _timer?.cancel();
    if (!_isOpen || _remaining <= 0) return;
    _timer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted) {
        t.cancel();
        return;
      }
      setState(() {
        _remaining--;
        if (_remaining <= 0 || !_isOpen) t.cancel();
      });
    });
  }

  void _scrollToEnd() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scroll.hasClients) {
        _scroll.jumpTo(_scroll.position.maxScrollExtent);
      }
    });
  }

  String _mmss(int secs) {
    final s = secs < 0 ? 0 : secs;
    return '${(s ~/ 60).toString().padLeft(2, '0')}:${(s % 60).toString().padLeft(2, '0')}';
  }

  // ---------------------------------------------------------------- actions

  Future<void> _send() async {
    final text = _input.text.trim();
    if (text.isEmpty || _busy) return;
    setState(() => _busy = true);
    final res = await HostApiService.sendMessage(
      conversationId: widget.conversationId,
      text: text,
    );
    if (!mounted) return;
    setState(() => _busy = false);
    if (res['success'] == true) {
      _input.clear();
      _changed = true;
      await _load(silent: true);
      _scrollToEnd();
    } else {
      showHostError(context, res['message']?.toString() ?? 'Could not send message');
    }
  }

  Future<bool> _confirm(String title, String body, String yes) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(title, style: TextStyle(fontWeight: FontWeight.w600)),
        content: Text(body, style: TextStyle(fontSize: 14)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text('Cancel', style: TextStyle(color: Colors.black54)),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(yes, style: TextStyle(color: _purple)),
          ),
        ],
      ),
    );
    return ok == true;
  }

  Future<void> _respond(String action) async {
    if (_busy) return;
    final accept = action == 'accept';
    final ok = await _confirm(
      accept ? 'Accept request' : 'Decline request',
      accept
          ? 'Do you want to accept this booking request?'
          : 'Do you want to decline this booking request?',
      accept ? 'Accept' : 'Decline',
    );
    if (!ok || !mounted) return;
    setState(() => _busy = true);
    final res = await HostApiService.respondToRequest(
      conversationId: widget.conversationId,
      action: action,
    );
    if (!mounted) return;
    setState(() => _busy = false);
    if (res['success'] == true) {
      _changed = true;
      _timer?.cancel();
      await _load(silent: true);
      if (!mounted) return;
      if (accept) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Request accepted. It is now in your Upcoming bookings.'),
          ),
        );
      }
    } else {
      showHostError(context, res['message']?.toString() ?? 'Could not update request');
    }
  }

  Future<void> _counter() async {
    final req = _request;
    if (req == null || _busy) return;
    final details = _toMap(req['details']);
    final moduleType = (req['moduleType'] ?? _conv?['moduleType'] ?? 'event').toString();
    final result = await Navigator.push<Map<String, dynamic>>(
      context,
      MaterialPageRoute(
        builder: (_) => HostCounterOfferScreen(
          moduleType: moduleType,
          initialTerms: {
            ...details,
            'price': req['price'] ?? 0,
            'taxes': req['taxes'] ?? 0,
          },
        ),
      ),
    );
    if (result == null || !mounted) return;
    setState(() => _busy = true);
    final cleanDetails = Map<String, dynamic>.from(result)
      ..remove('moduleType')
      ..remove('price')
      ..remove('taxes');
    final res = await HostApiService.sendCounterOffer(
      conversationId: widget.conversationId,
      moduleType: moduleType,
      details: cleanDetails,
      price: (result['price'] as num?) ?? 0,
      taxes: (result['taxes'] as num?) ?? 0,
    );
    if (!mounted) return;
    setState(() => _busy = false);
    if (res['success'] == true) {
      _changed = true;
      await _load(silent: true);
      if (mounted) _scrollToEnd();
    } else {
      showHostError(context, res['message']?.toString() ?? 'Could not send counter offer');
    }
  }

  Future<void> _callCustomer() async {
    final raw = (_conv?['customerPhone'] ?? _conv?['participantPhone'] ?? _conv?['phone'] ?? '').toString();
    final clean = raw.replaceAll(RegExp(r'[^0-9+]'), '');
    if (clean.isEmpty) {
      if (mounted) showHostError(context, 'Customer phone number is not available');
      return;
    }
    final uri = Uri.parse('tel:$clean');
    try {
      await launchUrl(uri);
    } catch (_) {
      if (mounted) showHostError(context, 'Could not open phone dialer');
    }
  }

  // ------------------------------------------------------------------ build

  @override
  Widget build(BuildContext context) {
    final title = (_conv?['customerName'] ?? _conv?['name'] ?? '').toString().trim();
    final barTitle = title.isNotEmpty ? title : 'Guest';

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) Navigator.pop(context, _changed);
      },
      child: Scaffold(
        backgroundColor: Colors.white,
        body: SafeArea(
          child: Column(
            children: [
              ChatWindowHeader(
                contactName: barTitle,
                showTabs: false,
                onCallTap: _callCustomer,
                onBackTap: () => Navigator.pop(context, _changed),
              ),
              Expanded(child: _content()),
            ],
          ),
        ),
      ),
    );
  }

  String _eventTitle(Map<String, dynamic> req, String fallback) {
    final details = req['details'] as Map?;
    final hall = (details?['Hall'] ?? details?['hall'])?.toString();
    return (hall == null || hall.isEmpty) ? fallback : hall;
  }

  static bool _isOfferMsg(Map<String, dynamic> m) {
    final t = (m['messageType'] ?? '').toString();
    return t == 'offer_card' || t == 'proposal_card';
  }

  static String _prettyFieldLabel(String key) {
    const labels = <String, String>{
      'checkIn': 'Check-in',
      'checkOut': 'Check-out',
      'roomType': 'Room Type',
      'rooms': 'Rooms',
      'adults': 'Adults',
      'children': 'Children',
      'eventType': 'Event',
      'event': 'Event',
      'date': 'Date',
      'time': 'Time',
      'hall': 'Hall',
      'guests': 'Guest',
      'vegPlates': 'Veg plate',
      'nonVegPlates': 'Non veg plate',
      'acRooms': 'AC rooms',
      'deluxeRooms': 'Deluxe rooms',
    };
    return labels[key] ?? key;
  }

  Widget _content() {
    if (_loading) {
      return const Center(child: CircularProgressIndicator(color: _purple));
    }
    if (_error != null) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: Text(_error!,
                  textAlign: TextAlign.center, style: TextStyle(fontSize: 14)),
            ),
            const SizedBox(height: 12),
            ElevatedButton(
              onPressed: _load,
              style: ElevatedButton.styleFrom(backgroundColor: _purple),
              child: Text('Retry', style: TextStyle(color: Colors.white)),
            ),
          ],
        ),
      );
    }

    final req = _request;
    final messages = (_conv?['messages'] as List? ?? []).map(_toMap).toList();
    final hasOfferCards = messages.any(_isOfferMsg);
    final latestOfferIdx = messages.lastIndexWhere(_isOfferMsg);
    final children = <Widget>[];

    if (req != null && _isOpen) {
      children.add(_banner());
      children.add(const SizedBox(height: 12));
    }

    if (req != null && !hasOfferCards) {
      children.add(Text(
        'Customer : ${_conv?['name'] ?? ''}',
        style: TextStyle(fontSize: 14, fontWeight: FontWeight.w500),
      ));
      children.add(const SizedBox(height: 10));
      children.add(_requestBubble(req));
      if (_isOpen) {
        children.add(const SizedBox(height: 10));
        children.add(_actions());
      }
      children.add(const SizedBox(height: 16));
    }

    for (var i = 0; i < messages.length; i++) {
      final m = messages[i];
      if (_isOfferMsg(m)) {
        children.add(_offerCardBubble(m, isLatest: i == latestOfferIdx));
      } else {
        children.add(_messageBubble(m));
      }
    }

    return Column(
      children: [
        Expanded(
          child: ListView(
            controller: _scroll,
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 12),
            children: children,
          ),
        ),
        _inputBar(),
      ],
    );
  }

  Widget _offerCardBubble(Map<String, dynamic> m, {required bool isLatest}) {
    final fromHost = (m['from'] ?? m['sender']) == 'host';
    final pd = m['proposalData'] is Map
        ? Map<String, dynamic>.from(m['proposalData'] as Map)
        : <String, dynamic>{};
    final details = pd['details'] is Map
        ? Map<String, dynamic>.from(pd['details'] as Map)
        : <String, dynamic>{};
    final price = (pd['price'] ?? pd['proposedAmount'] ?? 0) as num;
    final taxes = (pd['taxes'] ?? pd['proposedTaxAmount'] ?? 0) as num;
    final note = (pd['note'] ?? '').toString().trim();
    final moduleType = (pd['moduleType'] ?? _conv?['moduleType'] ?? 'stay').toString().toLowerCase();
    final latestReq = _request;
    final status = (m['offerStatus'] ?? (isLatest && latestReq != null ? latestReq['status'] : null) ?? 'pending')
        .toString()
        .toLowerCase();
    final time = formatIstTime(m['formattedTime'] ?? m['time'] ?? m['timestamp']);
    final canAct = isLatest && !fromHost && status == 'pending' && _remaining > 0;

    final Color badgeBg;
    final Color badgeFg;
    final String badgeText;
    switch (status) {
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
        badgeBg = _purple.withValues(alpha: 0.12);
        badgeFg = _purple;
        badgeText = 'Pending';
    }

    final priceLine = moduleType == 'event'
        ? '₹${_inr(price)} + ₹${_inr(taxes)} taxes and charges'
        : 'Rs. ${_inr(price)} + ₹${_inr(taxes)} taxes and charges';

    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Column(
        crossAxisAlignment: fromHost ? CrossAxisAlignment.end : CrossAxisAlignment.start,
        children: [
          Container(
            width: MediaQuery.of(context).size.width * 0.84,
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: status == 'pending' ? _purple.withValues(alpha: 0.45) : const Color(0xFFE5E4ED),
                width: status == 'pending' ? 1.4 : 1,
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.04),
                  blurRadius: 8,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(
                      Icons.local_offer_outlined,
                      size: 16,
                      color: status == 'countered' ? Colors.black45 : _purple,
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        fromHost ? 'Host Counter-Offer' : 'Customer Offer Request',
                        style: TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w600,
                          color: status == 'countered' ? Colors.black54 : _purple,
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
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: badgeFg,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                const Divider(height: 1, color: Color(0xFFEEEAF7)),
                const SizedBox(height: 10),
                for (final e in details.entries)
                  if ('${e.value}'.trim().isNotEmpty && e.key != 'note')
                    Padding(
                      padding: const EdgeInsets.only(bottom: 4),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          SizedBox(
                            width: 105,
                            child: Text(
                              _prettyFieldLabel(e.key),
                              style: const TextStyle(fontSize: 12.5, color: Colors.black54),
                            ),
                          ),
                          const Text(': ', style: TextStyle(fontSize: 12.5, color: Colors.black54)),
                          Expanded(
                            child: Text(
                              '${e.value}',
                              style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600),
                            ),
                          ),
                        ],
                      ),
                    ),
                const SizedBox(height: 6),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF6F4FC),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    priceLine,
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: _purple,
                    ),
                  ),
                ),
                if (note.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Text(
                    'Note: $note',
                    style: const TextStyle(fontSize: 12.5, color: Colors.black87),
                  ),
                ],
                if (time.isNotEmpty) ...[
                  const SizedBox(height: 6),
                  Align(
                    alignment: Alignment.centerRight,
                    child: Text(
                      time,
                      style: const TextStyle(fontSize: 10, color: Colors.black45),
                    ),
                  ),
                ],
              ],
            ),
          ),
          if (canAct) ...[
            const SizedBox(height: 8),
            _actions(),
          ],
        ],
      ),
    );
  }

  Widget _banner() {
    final expired = _remaining <= 0;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: _purple.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        expired
            ? 'This request has expired'
            : 'Reply within ${_mmss(_remaining)} to avoid cancellation',
        style: TextStyle(
            fontSize: 13, fontWeight: FontWeight.w500, color: _purple),
      ),
    );
  }

  Widget _requestBubble(Map<String, dynamic> req) {
    final details = _toMap(req['details']);
    final price = (req['price'] as num?) ?? 0;
    final taxes = (req['taxes'] as num?) ?? 0;
    final isEvent = req['kind'] == 'event';
    final priceLine = isEvent
        ? '₹${_inr(price)} + ₹${_inr(taxes)} taxes and charges'
        : 'Rs. ${_inr(price)}+₹${_inr(taxes)} Taxes and charges';
    final lines = <String>[
      for (final e in details.entries) '${e.key} : ${e.value}',
      priceLine,
    ];
    final style = TextStyle(fontSize: 13, color: Colors.white, height: 1.5);
    return Align(
      alignment: Alignment.centerRight,
      child: Container(
        constraints: BoxConstraints(maxWidth: MediaQuery.of(context).size.width * 0.8),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: _purple,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            for (final l in lines) Text(l, style: style),
            const SizedBox(height: 4),
            Align(
              alignment: Alignment.centerRight,
              child: Text(
                _firstMessageTime(),
                style: TextStyle(
                    fontSize: 10, color: Colors.white.withValues(alpha: 0.8)),
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _firstMessageTime() {
    final msgs = _conv?['messages'] as List? ?? [];
    if (msgs.isEmpty) return (_conv?['time'] ?? '').toString();
    return ((msgs.first as Map)['time'] ?? '').toString();
  }

  Widget _actions() {
    final enabled = _remaining > 0 && !_busy;
    return Align(
      alignment: Alignment.centerRight,
      child: Wrap(
        spacing: 8,
        children: [
          _pill('Accept', true, enabled ? () => _respond('accept') : null),
          _pill('Counter offer', false, enabled ? _counter : null),
          _pill('Decline', false, enabled ? () => _respond('decline') : null),
        ],
      ),
    );
  }

  Widget _pill(String label, bool filled, VoidCallback? onTap) {
    final disabled = onTap == null;
    final color = disabled ? Colors.black26 : _purple;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
        decoration: BoxDecoration(
          color: filled ? color : Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: color),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w500,
            color: filled ? Colors.white : color,
          ),
        ),
      ),
    );
  }

  Widget _messageBubble(Map<String, dynamic> m) {
    final from = m['from'];
    final text = (m['text'] ?? '').toString();
    final time = formatIstTime(m['formattedTime'] ?? m['time'] ?? m['timestamp']);

    if (from == 'system') {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Center(
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: const Color(0xFFF5F5F7),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Text(text,
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 12, color: Colors.black54)),
          ),
        ),
      );
    }

    final mine = from == 'host';
    final guestName = (_conv?['name'] ?? 'G').toString();
    final initials = guestName.trim().isNotEmpty ? guestName.trim()[0].toUpperCase() : 'G';
    return ChatMessageBubble(
      isMe: mine,
      text: text,
      time: time,
      senderInitials: initials,
      attachmentPath: m['attachmentPath']?.toString(),
      attachmentName: m['attachmentName']?.toString(),
    );
  }

  Widget _inputBar() {
    return ChatInputBar(
      controller: _input,
      onSend: _send,
      onAttachmentPicked: (path, name) {
        setState(() {
          final list = (_conv?['messages'] as List?)?.toList() ?? [];
          list.add({
            'from': 'host',
            'text': '',
            'time': 'Now',
            'attachmentPath': path,
            'attachmentName': name,
          });
          _conv = {...?_conv, 'messages': list};
        });
      },
    );
  }
}

/// Bottom sheet with an editable copy of the request details.
class _CounterOfferSheet extends StatefulWidget {
  const _CounterOfferSheet({
    required this.details,
    required this.price,
    required this.taxes,
  });

  final Map<String, dynamic> details;
  final num price;
  final num taxes;

  @override
  State<_CounterOfferSheet> createState() => _CounterOfferSheetState();
}

class _CounterOfferSheetState extends State<_CounterOfferSheet> {
  late final Map<String, TextEditingController> _fields;
  late final TextEditingController _price;
  late final TextEditingController _taxes;

  @override
  void initState() {
    super.initState();
    _fields = {
      for (final e in widget.details.entries)
        e.key: TextEditingController(text: '${e.value}'),
    };
    _price = TextEditingController(text: widget.price.toString());
    _taxes = TextEditingController(text: widget.taxes.toString());
  }

  @override
  void dispose() {
    for (final c in _fields.values) {
      c.dispose();
    }
    _price.dispose();
    _taxes.dispose();
    super.dispose();
  }

  void _submit() {
    final price = num.tryParse(_price.text.trim());
    final taxes = num.tryParse(_taxes.text.trim());
    if (price == null || price < 0) {
      showHostError(context, 'Enter a valid price');
      return;
    }
    if (taxes == null || taxes < 0) {
      showHostError(context, 'Enter valid taxes');
      return;
    }
    Navigator.pop(context, <String, dynamic>{
      'details': <String, dynamic>{
        for (final e in _fields.entries) e.key: e.value.text.trim(),
      },
      'price': price,
      'taxes': taxes,
    });
  }

  Widget _label(String text) => Padding(
        padding: const EdgeInsets.only(top: 12, bottom: 6),
        child: Text(text,
            style: TextStyle(fontSize: 13, fontWeight: FontWeight.w500)),
      );

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      child: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Counter offer',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600)),
              for (final e in _fields.entries) ...[
                _label(e.key),
                HostTextField(controller: e.value, hint: e.key),
              ],
              _label('Price'),
              HostTextField(controller: _price, hint: 'Price', numeric: true),
              _label('Taxes and charges'),
              HostTextField(controller: _taxes, hint: 'Taxes', numeric: true),
              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                height: 48,
                child: ElevatedButton(
                  onPressed: _submit,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: _purple,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
                  ),
                  child: Text('Send',
                      style: TextStyle(
                          color: Colors.white, fontWeight: FontWeight.w600)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

