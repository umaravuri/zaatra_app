import 'package:flutter/material.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../services/stay_api_service.dart';
import '../../../widgets/chat_window_widgets.dart';
import 'stay_request_change_screen.dart';

class StayHostChatScreen extends StatefulWidget {
  final String propertyId;
  final String propertyTitle;
  final String propertyLocation;

  const StayHostChatScreen({
    super.key,
    required this.propertyId,
    required this.propertyTitle,
    this.propertyLocation = '',
  });

  @override
  State<StayHostChatScreen> createState() => _StayHostChatScreenState();
}

class _StayHostChatScreenState extends State<StayHostChatScreen> {
  final TextEditingController _messageController = TextEditingController();
  final ScrollController _scrollController = ScrollController();

  final List<Map<String, dynamic>> _messages = [];
  bool _isSending = false;

  Future<void> _sendMessage() async {
    final text = _messageController.text.trim();
    if (text.isEmpty || _isSending) return;

    setState(() {
      _isSending = true;
      _messages.add({
        'isMe': true,
        'text': text,
        'time': 'Just now',
      });
      _messageController.clear();
    });

    try {
      final res = await StayApiService.messageHost(
        widget.propertyId,
        message: text,
        customerName: 'Guest',
        customerPhone: '',
      );
      if (mounted) {
        final reply = (res['message'] ?? 'Your question has been sent to the host.').toString();
        setState(() {
          _messages.add({
            'isMe': false,
            'text': reply,
            'time': 'Just now',
          });
        });
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to send message: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _isSending = false);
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
    _messageController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Column(
          children: [
            ChatWindowHeader(
              contactName: widget.propertyTitle,
              messagesCount: _messages.length,
            ),
            Expanded(
              child: ListView(
                controller: _scrollController,
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
                children: [
                  const ChatDatePill(label: 'Today'),

                  ..._messages.map((msg) {
                    final isMe = msg['isMe'] == true;
                    final text = (msg['text'] ?? '').toString();
                    final time = (msg['time'] ?? '').toString();

                    return ChatMessageBubble(
                      isMe: isMe,
                      text: text,
                      time: time,
                      senderInitials: widget.propertyTitle.trim().isNotEmpty
                          ? widget.propertyTitle.trim()[0].toUpperCase()
                          : 'H',
                      attachmentPath: msg['attachmentPath']?.toString(),
                      attachmentName: msg['attachmentName']?.toString(),
                    );
                  }),

                  const SizedBox(height: 8),

                  // Host Counter-Offer Card
                  _buildCounterOfferCard(context, widget.propertyTitle),
                ],
              ),
            ),

            ChatInputBar(
              controller: _messageController,
              onSend: _sendMessage,
              onAttachmentPicked: (path, name) {
                setState(() {
                  _messages.add({
                    'isMe': true,
                    'text': '',
                    'time': '10:35 AM',
                    'attachmentPath': path,
                    'attachmentName': name,
                  });
                });
                Future.delayed(const Duration(milliseconds: 100), () {
                  if (_scrollController.hasClients) {
                    _scrollController.animateTo(
                      _scrollController.position.maxScrollExtent,
                      duration: const Duration(milliseconds: 250),
                      curve: Curves.easeOut,
                    );
                  }
                });
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCounterOfferCard(BuildContext context, String propertyTitle) {
    return Container(
      margin: const EdgeInsets.only(top: 8, bottom: 16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.primary.withValues(alpha: 0.25), width: 1.2),
        boxShadow: [
          BoxShadow(
            color: AppColors.primary.withValues(alpha: 0.08),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(Icons.local_offer_rounded, color: AppColors.primary, size: 20),
              SizedBox(width: 8),
              Text(
                'Host Counter-Offer Proposal',
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.bold,
                  color: AppColors.primary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          const Divider(height: 1, color: Color(0xFFEFEBF6)),
          const SizedBox(height: 12),

          // Proposal specs matching request 4.png
          _buildProposalRow('Check In', 'Friday 14 Aug 2026, 11:00 AM'),
          const SizedBox(height: 6),
          _buildProposalRow('Check Out', 'Sat 15 Aug 2026, 11:00 AM'),
          const SizedBox(height: 6),
          _buildProposalRow('Rooms', '4 Rooms (2 Deluxe AC, 2 Standard)'),
          const SizedBox(height: 6),
          _buildProposalRow('Occupancy', '4 Adults , 0 Children'),
          const SizedBox(height: 10),

          // Price Tag
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: const Color(0xFFF3EDF7),
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Offered Special Rate:',
                  style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.textSecondary),
                ),
                Text(
                  '₹ 22,000 Total',
                  style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: AppColors.primary),
                ),
              ],
            ),
          ),

          const SizedBox(height: 16),

          // Actions: Accept & Continue / Request Changes
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => const StayRequestChangeScreen(),
                      ),
                    );
                  },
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
                  onPressed: () {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Checkout is temporarily unavailable')),
                    );
                  },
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
      ),
    );
  }

  Widget _buildProposalRow(String label, String value) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 80,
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