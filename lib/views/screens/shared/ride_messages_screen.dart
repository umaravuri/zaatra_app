import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../core/constants/app_colors.dart';
import '../../../services/driver_service.dart';
import '../../../services/ride_service.dart';

class RideChatMessage {
  final String text;
  final String time;
  final bool isMe;
  final bool isRead;
  final String? imagePath;

  const RideChatMessage({
    required this.text,
    required this.time,
    required this.isMe,
    this.isRead = false,
    this.imagePath,
  });
}

class RideMessagesScreen extends StatefulWidget {
  final String? conversationId;
  final String? bookingId;
  final String? rideId;
  final String contactName;
  final String contactInitials;
  final String? contactPhone;
  final String dateLabel;
  final int messagesCount;
  final int requestsCount;
  final VoidCallback? onCallTap;
  final String? selfAvatarAsset;
  final List<RideChatMessage>? initialMessages;
  final bool isDriver;

  const RideMessagesScreen({
    super.key,
    this.conversationId,
    this.bookingId,
    this.rideId,
    this.contactName = 'Chat',
    this.contactInitials = 'CH',
    this.contactPhone,
    this.dateLabel = 'Today',
    this.messagesCount = 0,
    this.requestsCount = 0,
    this.onCallTap,
    this.selfAvatarAsset,
    this.initialMessages,
    this.isDriver = false,
  });

  @override
  State<RideMessagesScreen> createState() => _RideMessagesScreenState();
}

class _RideMessagesScreenState extends State<RideMessagesScreen> {
  final TextEditingController _messageController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  final ImagePicker _imagePicker = ImagePicker();

  int _selectedTabIndex = 0; // 0: Messages, 1: Requests
  bool _isLoadingHistory = false;

  late List<RideChatMessage> _messages;
  String _contactPhone = '';

  @override
  void initState() {
    super.initState();
    _contactPhone = (widget.contactPhone ?? '').trim();
    _messages = widget.initialMessages != null
        ? List<RideChatMessage>.from(widget.initialMessages!)
        : <RideChatMessage>[];

    _loadHistory();
  }

  Future<void> _launchPhoneCall() async {
    final cleaned = _contactPhone.replaceAll(RegExp(r'[^0-9+]'), '');
    if (cleaned.isEmpty) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Phone number is not available.')),
      );
      return;
    }
    try {
      final ok = await launchUrl(
        Uri(scheme: 'tel', path: cleaned),
        mode: LaunchMode.externalApplication,
      );
      if (!ok && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Could not open the phone dialer.'),
            backgroundColor: Colors.redAccent,
          ),
        );
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Could not open the phone dialer.'),
            backgroundColor: Colors.redAccent,
          ),
        );
      }
    }
  }

  Future<void> _loadHistory() async {
    final hasDriverConv = widget.isDriver &&
        widget.conversationId != null &&
        widget.conversationId!.isNotEmpty;
    final hasBooking = !widget.isDriver &&
        widget.bookingId != null &&
        widget.bookingId!.isNotEmpty;
    final hasCustomerConv = !widget.isDriver &&
        widget.conversationId != null &&
        widget.conversationId!.isNotEmpty;

    if (!hasDriverConv && !hasBooking && !hasCustomerConv) return;

    setState(() => _isLoadingHistory = true);
    try {
      Map<String, dynamic> res = {};
      if (hasDriverConv) {
        res = await DriverService.getConversationMessages(widget.conversationId!);
      } else if (hasBooking) {
        res = await RideService.getDriverChat(widget.bookingId!);
      } else if (hasCustomerConv) {
        res = await RideService.getCustomerConversation(widget.conversationId!);
      }

      if (!mounted) return;
      final conv = res['conversation'] is Map ? res['conversation'] as Map : null;
      final driverMap = res['driver'] is Map ? res['driver'] as Map : null;
      final passengerMap = res['passenger'] is Map ? res['passenger'] as Map : null;
      final extractedPhone = (widget.isDriver
              ? (conv?['participantPhone'] ??
                  passengerMap?['phone'] ??
                  res['participantPhone'] ??
                  conv?['passengerPhone'] ??
                  '')
              : (conv?['driverPhone'] ??
                  driverMap?['phone'] ??
                  res['driverPhone'] ??
                  ''))
          .toString()
          .trim();
      if (extractedPhone.isNotEmpty) {
        _contactPhone = extractedPhone;
      }

      final rawList = res['messages'] ?? conv?['messages'];

      if (res['success'] == true && rawList is List) {
        setState(() {
          _messages = rawList.map<RideChatMessage>((m) {
            final map = m is Map ? m : <String, dynamic>{};
            final sender = (map['sender'] ?? '').toString().toLowerCase();
            final bool isMe = map['isMe'] == true ||
                (widget.isDriver
                    ? sender == 'driver'
                    : (sender == 'customer' || sender == 'passenger' || sender == 'user'));
            return RideChatMessage(
              text: (map['text'] ?? map['message'] ?? map['content'] ?? '').toString(),
              time: (map['formattedTime'] ?? map['time'] ?? map['timestamp'] ?? '').toString(),
              isMe: isMe,
              isRead: map['isRead'] == true,
            );
          }).toList();
        });
        _scrollToBottom();
      }
    } catch (_) {} finally {
      if (mounted) {
        setState(() => _isLoadingHistory = false);
      }
    }
  }

  @override
  void dispose() {
    _messageController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  String _formattedCurrentTime() {
    final now = TimeOfDay.now();
    final hour = now.hourOfPeriod == 0 ? 12 : now.hourOfPeriod;
    final minute = now.minute.toString().padLeft(2, '0');
    final period = now.period == DayPeriod.am ? 'AM' : 'PM';
    return '$hour:$minute $period';
  }

  Future<void> _sendMessage() async {
    final text = _messageController.text.trim();
    if (text.isEmpty) return;

    final newMsg = RideChatMessage(
      text: text,
      time: _formattedCurrentTime(),
      isMe: true,
      isRead: true,
    );

    setState(() {
      _messages.add(newMsg);
      _messageController.clear();
    });
    _scrollToBottom();

    if (widget.isDriver &&
        widget.conversationId != null &&
        widget.conversationId!.isNotEmpty) {
      bool sent = false;
      try {
        final res = await DriverService.replyToConversation(
          conversationId: widget.conversationId!,
          text: text,
        );
        sent = res['success'] == true;
      } catch (_) {}

      if (!sent && mounted) {
        setState(() {
          _messages.remove(newMsg);
          _messageController.text = text;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Message not sent. Please check your connection and try again.'),
            backgroundColor: Colors.redAccent,
          ),
        );
      }
    } else if (!widget.isDriver) {
      bool sent = false;
      try {
        Map<String, dynamic> res = {};
        if (widget.bookingId != null && widget.bookingId!.isNotEmpty) {
          res = await RideService.sendDriverChatMessage(
            bookingId: widget.bookingId!,
            text: text,
          );
        } else if (widget.conversationId != null && widget.conversationId!.isNotEmpty) {
          res = await RideService.sendCustomerMessage(
            conversationId: widget.conversationId!,
            text: text,
          );
        } else if (widget.rideId != null && widget.rideId!.isNotEmpty) {
          res = await RideService.sendRideMessage(
            rideId: widget.rideId!,
            text: text,
            bookingId: widget.bookingId,
          );
        }
        sent = res['success'] == true;
      } catch (_) {}

      if (!sent && mounted) {
        setState(() {
          _messages.remove(newMsg);
          _messageController.text = text;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Message not sent. Please check your connection and try again.'),
            backgroundColor: Colors.redAccent,
          ),
        );
      }
    }
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 250),
          curve: Curves.easeOut,
        );
      }
    });
  }

  Future<void> _pickImage(ImageSource source) async {
    try {
      final picked = await _imagePicker.pickImage(
        source: source,
        imageQuality: 80,
      );
      if (picked == null || !mounted) return;

      setState(() {
        _messages.add(
          RideChatMessage(
            text: '',
            time: _formattedCurrentTime(),
            isMe: true,
            isRead: true,
            imagePath: picked.path,
          ),
        );
      });
      _scrollToBottom();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Could not pick image: $e'),
          backgroundColor: Colors.redAccent,
        ),
      );
    }
  }

  void _showAttachOptionsSheet() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (ctx) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: Colors.grey.shade300,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
                const SizedBox(height: 16),
                ListTile(
                  leading: Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: const Color(0xFFEDE7F6),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Icon(
                      Icons.camera_alt_rounded,
                      color: Color(0xFF4F1B9D),
                    ),
                  ),
                  title: const Text(
                    'Camera',
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      color: Color(0xFF1E1E2D),
                    ),
                  ),
                  onTap: () {
                    Navigator.pop(ctx);
                    _pickImage(ImageSource.camera);
                  },
                ),
                const SizedBox(height: 6),
                ListTile(
                  leading: Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: const Color(0xFFEDE7F6),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Icon(
                      Icons.image_rounded,
                      color: Color(0xFF4F1B9D),
                    ),
                  ),
                  title: const Text(
                    'Upload Image',
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      color: Color(0xFF1E1E2D),
                    ),
                  ),
                  onTap: () {
                    Navigator.pop(ctx);
                    _pickImage(ImageSource.gallery);
                  },
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Column(
          children: [
            _buildHeader(),
            _buildSegmentedTabs(),
            _buildContactBar(),
            const Divider(height: 1, color: Color(0xFFEEEEF2)),
            Expanded(
              child: _selectedTabIndex == 0
                  ? _buildMessagesList()
                  : _buildEmptyRequestsView(),
            ),
            if (_selectedTabIndex == 0) _buildInputBar(),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(8, 8, 16, 10),
      child: Row(
        children: [
          IconButton(
            onPressed: () => Navigator.maybePop(context),
            icon: const Icon(
              Icons.arrow_back_ios_new_rounded,
              size: 20,
              color: Color(0xFF1E1E2D),
            ),
          ),
          const Expanded(
            child: Text(
              'Messages',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: Color(0xFF1E1E2D),
              ),
            ),
          ),
          const SizedBox(width: 40),
        ],
      ),
    );
  }

  Widget _buildSegmentedTabs() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 6),
      child: Container(
        height: 44,
        decoration: BoxDecoration(
          color: const Color(0xFFEBEAF2),
          borderRadius: BorderRadius.circular(22),
        ),
        child: Row(
          children: [
            Expanded(
              child: _buildTabItem(
                label: 'Messages (${widget.messagesCount})',
                isSelected: _selectedTabIndex == 0,
                onTap: () => setState(() => _selectedTabIndex = 0),
              ),
            ),
            Expanded(
              child: _buildTabItem(
                label: 'Requests (${widget.requestsCount})',
                isSelected: _selectedTabIndex == 1,
                onTap: () => setState(() => _selectedTabIndex = 1),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTabItem({
    required String label,
    required bool isSelected,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: isSelected ? const Color(0xFF4F1B9D) : Colors.transparent,
          borderRadius: BorderRadius.circular(22),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w600,
            color: isSelected ? Colors.white : const Color(0xFF4B4B5A),
          ),
        ),
      ),
    );
  }

  Widget _buildContactBar() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 14, 16, 14),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: const BoxDecoration(
              color: Color(0xFFE9E2F8),
              shape: BoxShape.circle,
            ),
            alignment: Alignment.center,
            child: Text(
              widget.contactInitials,
              style: const TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.bold,
                color: Color(0xFF4F1B9D),
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              widget.contactName,
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: Color(0xFF1E1E2D),
              ),
            ),
          ),
          Container(
            height: 26,
            width: 1,
            color: const Color(0xFFE4E4EC),
          ),
          const SizedBox(width: 8),
          IconButton(
            onPressed: widget.onCallTap ?? _launchPhoneCall,
            icon: const Icon(
              Icons.phone_outlined,
              color: Color(0xFF4F1B9D),
              size: 24,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMessagesList() {
    return ListView(
      controller: _scrollController,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      children: [
        Center(
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
            decoration: BoxDecoration(
              color: const Color(0xFFE9E2F8),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Text(
              widget.dateLabel,
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w500,
                color: Color(0xFF4B4B5A),
              ),
            ),
          ),
        ),
        const SizedBox(height: 18),
        if (_isLoadingHistory && _messages.isEmpty)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 40),
            child: Center(
              child: CircularProgressIndicator(color: Color(0xFF4F1B9D)),
            ),
          )
        else if (_messages.isEmpty)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 40),
            child: Center(
              child: Text(
                'No messages yet. Say hello!',
                style: TextStyle(fontSize: 13, color: Color(0xFF7A7A8C)),
              ),
            ),
          )
        else
          ..._messages.map(_buildMessageBubble),
      ],
    );
  }

  Widget _buildMessageBubble(RideChatMessage msg) {
    if (msg.isMe) {
      return Padding(
        padding: const EdgeInsets.only(bottom: 14),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.end,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Flexible(
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                decoration: BoxDecoration(
                  color: const Color(0xFFE2D3FA),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    if (msg.imagePath != null) ...[
                      ClipRRect(
                        borderRadius: BorderRadius.circular(10),
                        child: Image.file(
                          File(msg.imagePath!),
                          width: 180,
                          height: 180,
                          fit: BoxFit.cover,
                        ),
                      ),
                      if (msg.text.isNotEmpty) const SizedBox(height: 6),
                    ],
                    if (msg.text.isNotEmpty)
                      Text(
                        msg.text,
                        style: const TextStyle(
                          fontSize: 14,
                          color: Color(0xFF1E1E2D),
                        ),
                      ),
                    const SizedBox(height: 4),
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          msg.time,
                          style: const TextStyle(
                            fontSize: 11,
                            color: Color(0xFF6B6B7A),
                          ),
                        ),
                        if (msg.isRead) ...[
                          const SizedBox(width: 4),
                          const Icon(
                            Icons.done_all_rounded,
                            size: 14,
                            color: Color(0xFF4F1B9D),
                          ),
                        ],
                      ],
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(width: 8),
            CircleAvatar(
              radius: 17,
              backgroundColor: const Color(0xFFE9E2F8),
              backgroundImage: widget.selfAvatarAsset != null
                  ? AssetImage(widget.selfAvatarAsset!)
                  : null,
              child: widget.selfAvatarAsset == null
                  ? const Icon(
                      Icons.person_rounded,
                      size: 18,
                      color: Color(0xFF4F1B9D),
                    )
                  : null,
            ),
          ],
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 34,
            height: 34,
            decoration: const BoxDecoration(
              color: Color(0xFFE9E2F8),
              shape: BoxShape.circle,
            ),
            alignment: Alignment.center,
            child: Text(
              widget.contactInitials,
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.bold,
                color: Color(0xFF4F1B9D),
              ),
            ),
          ),
          const SizedBox(width: 8),
          Flexible(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF1F2F6),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Text(
                    msg.text,
                    style: TextStyle(
                      fontSize: msg.text == '👍' ? 24 : 14,
                      color: const Color(0xFF1E1E2D),
                    ),
                  ),
                ),
                const SizedBox(height: 4),
                Padding(
                  padding: const EdgeInsets.only(left: 4),
                  child: Text(
                    msg.time,
                    style: const TextStyle(
                      fontSize: 11,
                      color: Color(0xFF7A7A8C),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyRequestsView() {
    return const Center(
      child: Text(
        'No ride requests right now',
        style: TextStyle(
          fontSize: 14,
          color: AppColors.textSecondary,
        ),
      ),
    );
  }

  Widget _buildInputBar() {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 14),
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(
          top: BorderSide(color: Color(0xFFEEEEF2)),
        ),
      ),
      child: Row(
        children: [
          Expanded(
            child: Container(
              height: 48,
              padding: const EdgeInsets.symmetric(horizontal: 6),
              decoration: BoxDecoration(
                color: const Color(0xFFF1F2F6),
                borderRadius: BorderRadius.circular(24),
              ),
              child: Row(
                children: [
                  IconButton(
                    onPressed: _showAttachOptionsSheet,
                    icon: const Icon(
                      Icons.attach_file_rounded,
                      color: Color(0xFF4B4B5A),
                      size: 22,
                    ),
                  ),
                  Expanded(
                    child: TextField(
                      controller: _messageController,
                      textInputAction: TextInputAction.send,
                      onSubmitted: (_) => _sendMessage(),
                      decoration: const InputDecoration(
                        hintText: 'Type a message...',
                        hintStyle: TextStyle(
                          fontSize: 14,
                          color: Color(0xFF8E8E9E),
                        ),
                        border: InputBorder.none,
                        isDense: true,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(width: 10),
          GestureDetector(
            onTap: _sendMessage,
            child: Container(
              width: 48,
              height: 48,
              decoration: const BoxDecoration(
                color: Color(0xFF4F1B9D),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.send_rounded,
                color: Colors.white,
                size: 22,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
