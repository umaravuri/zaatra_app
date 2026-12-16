import 'dart:io';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

/// Shared 1-on-1 chat UI widgets matching the reference Messages layout.
class ChatWindowHeader extends StatelessWidget {
  final String contactName;
  final String? contactInitials;
  final int messagesCount;
  final int requestsCount;
  final int selectedTabIndex;
  final ValueChanged<int>? onTabChanged;
  final VoidCallback? onCallTap;
  final VoidCallback? onBackTap;
  final bool showTabs;

  const ChatWindowHeader({
    super.key,
    required this.contactName,
    this.contactInitials,
    this.messagesCount = 0,
    this.requestsCount = 0,
    this.selectedTabIndex = 0,
    this.onTabChanged,
    this.onCallTap,
    this.onBackTap,
    this.showTabs = true,
  });

  static const Color _primaryPurple = Color(0xFF4A148C);

  String _computeInitials(String name) {
    final parts = name.trim().split(RegExp(r'\s+')).where((e) => e.isNotEmpty).toList();
    if (parts.isEmpty) return 'U';
    if (parts.length == 1) return parts.first[0].toUpperCase();
    return '${parts.first[0]}${parts.last[0]}'.toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    final initials = (contactInitials != null && contactInitials!.trim().isNotEmpty)
        ? contactInitials!.trim().toUpperCase()
        : _computeInitials(contactName);

    return Container(
      color: Colors.white,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Top AppBar: <  Messages
          Padding(
            padding: const EdgeInsets.fromLTRB(4, 6, 16, 8),
            child: Row(
              children: [
                IconButton(
                  tooltip: 'Back',
                  icon: const Icon(Icons.arrow_back_ios_new_rounded, color: Color(0xFF1A1A1A), size: 20),
                  onPressed: onBackTap ?? () => Navigator.pop(context),
                ),
                const Expanded(
                  child: Text(
                    'Messages',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF1A1A1A),
                    ),
                  ),
                ),
                const SizedBox(width: 48),
              ],
            ),
          ),

          // Segmented Toggle: Messages (N) | Requests (N)
          if (showTabs)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
              child: Container(
                height: 40,
                decoration: BoxDecoration(
                  color: const Color(0xFFF0EFF5),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: _SegmentTab(
                        label: 'Messages ($messagesCount)',
                        isSelected: selectedTabIndex == 0,
                        onTap: () => onTabChanged?.call(0),
                      ),
                    ),
                    Expanded(
                      child: _SegmentTab(
                        label: 'Requests ($requestsCount)',
                        isSelected: selectedTabIndex == 1,
                        onTap: () => onTabChanged?.call(1),
                      ),
                    ),
                  ],
                ),
              ),
            ),

          const Divider(height: 1, color: Color(0xFFECEBF2)),

          // Contact Bar (no online/offline status)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 10, 12, 10),
            child: Row(
              children: [
                CircleAvatar(
                  radius: 20,
                  backgroundColor: const Color(0xFFEDE7F6),
                  child: Text(
                    initials,
                    style: const TextStyle(
                      color: _primaryPurple,
                      fontWeight: FontWeight.w600,
                      fontSize: 14,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    contactName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF1A1A1A),
                    ),
                  ),
                ),
                Container(
                  height: 28,
                  width: 1,
                  color: const Color(0xFFE5E4EC),
                ),
                const SizedBox(width: 4),
                IconButton(
                  tooltip: 'Call',
                  onPressed: onCallTap,
                  icon: const Icon(Icons.call_outlined, color: _primaryPurple, size: 22),
                ),
              ],
            ),
          ),
          const Divider(height: 1, color: Color(0xFFECEBF2)),
        ],
      ),
    );
  }
}

class _SegmentTab extends StatelessWidget {
  final String label;
  final bool isSelected;
  final VoidCallback onTap;

  const _SegmentTab({
    required this.label,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: isSelected ? const Color(0xFF4A148C) : Colors.transparent,
          borderRadius: BorderRadius.circular(20),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 13.5,
            fontWeight: FontWeight.w600,
            color: isSelected ? Colors.white : const Color(0xFF4A4A5A),
          ),
        ),
      ),
    );
  }
}

class ChatDatePill extends StatelessWidget {
  final String label;

  const ChatDatePill({
    super.key,
    required this.label,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Container(
        margin: const EdgeInsets.only(bottom: 14),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
        decoration: BoxDecoration(
          color: const Color(0xFFEBE6F7),
          borderRadius: BorderRadius.circular(14),
        ),
        child: Text(
          label,
          style: const TextStyle(
            fontSize: 11.5,
            fontWeight: FontWeight.w500,
            color: Color(0xFF5A566B),
          ),
        ),
      ),
    );
  }
}

class ChatMessageBubble extends StatelessWidget {
  final bool isMe;
  final String text;
  final String time;
  final String senderInitials;
  final String? attachmentPath;
  final String? attachmentName;

  const ChatMessageBubble({
    super.key,
    required this.isMe,
    required this.text,
    required this.time,
    this.senderInitials = 'U',
    this.attachmentPath,
    this.attachmentName,
  });

  Widget _buildAttachmentPreview() {
    if (attachmentPath == null || attachmentPath!.isEmpty) {
      return const SizedBox.shrink();
    }
    final lower = attachmentPath!.toLowerCase();
    final isSvg = lower.endsWith('.svg');

    if (isSvg) {
      return Container(
        margin: const EdgeInsets.only(bottom: 6),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.75),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.image_outlined, size: 20, color: Color(0xFF4A148C)),
            const SizedBox(width: 8),
            Flexible(
              child: Text(
                attachmentName ?? 'image.svg',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                  color: Color(0xFF1A1A1A),
                ),
              ),
            ),
          ],
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(10),
        child: Image.file(
          File(attachmentPath!),
          width: 180,
          height: 140,
          fit: BoxFit.cover,
          errorBuilder: (_, __, ___) => Container(
            width: 180,
            height: 80,
            color: Colors.black12,
            alignment: Alignment.center,
            child: const Icon(Icons.broken_image_outlined, color: Colors.black45),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (isMe) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 5),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.end,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Flexible(
              child: Container(
                constraints: BoxConstraints(maxWidth: MediaQuery.of(context).size.width * 0.7),
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                decoration: const BoxDecoration(
                  color: Color(0xFFDFD3FA),
                  borderRadius: BorderRadius.only(
                    topLeft: Radius.circular(16),
                    topRight: Radius.circular(16),
                    bottomLeft: Radius.circular(16),
                    bottomRight: Radius.circular(4),
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _buildAttachmentPreview(),
                    if (text.isNotEmpty)
                      Text(
                        text,
                        style: const TextStyle(
                          fontSize: 14.5,
                          color: Color(0xFF1A1A1A),
                          height: 1.35,
                        ),
                      ),
                    const SizedBox(height: 4),
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          time,
                          style: const TextStyle(
                            fontSize: 10.5,
                            color: Color(0xFF6B657D),
                          ),
                        ),
                        const SizedBox(width: 4),
                        const Icon(Icons.done_all_rounded, size: 14, color: Color(0xFF4A148C)),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(width: 8),
            const CircleAvatar(
              radius: 16,
              backgroundImage: AssetImage('assets/images/customer_avatar_38.png'),
              backgroundColor: Color(0xFFEDE7F6),
            ),
          ],
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.start,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          CircleAvatar(
            radius: 16,
            backgroundColor: const Color(0xFFEDE7F6),
            child: Text(
              senderInitials,
              style: const TextStyle(
                color: Color(0xFF4A148C),
                fontWeight: FontWeight.w600,
                fontSize: 12,
              ),
            ),
          ),
          const SizedBox(width: 8),
          Flexible(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  constraints: BoxConstraints(maxWidth: MediaQuery.of(context).size.width * 0.7),
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                  decoration: const BoxDecoration(
                    color: Color(0xFFF1F0F6),
                    borderRadius: BorderRadius.only(
                      topLeft: Radius.circular(16),
                      topRight: Radius.circular(16),
                      bottomLeft: Radius.circular(4),
                      bottomRight: Radius.circular(16),
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      _buildAttachmentPreview(),
                      if (text.isNotEmpty)
                        Text(
                          text,
                          style: const TextStyle(
                            fontSize: 14.5,
                            color: Color(0xFF1A1A1A),
                            height: 1.35,
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  time,
                  style: const TextStyle(
                    fontSize: 10.5,
                    color: Color(0xFF7B768C),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class ChatInputBar extends StatelessWidget {
  final TextEditingController controller;
  final bool isSending;
  final VoidCallback onSend;
  final void Function(String filePath, String fileName)? onAttachmentPicked;

  const ChatInputBar({
    super.key,
    required this.controller,
    this.isSending = false,
    required this.onSend,
    this.onAttachmentPicked,
  });

  static const Set<String> _allowedExtensions = {'png', 'jpeg', 'svg'};

  bool _isAllowedFile(String path) {
    final dotIndex = path.lastIndexOf('.');
    if (dotIndex < 0 || dotIndex == path.length - 1) return false;
    final ext = path.substring(dotIndex + 1).toLowerCase();
    return _allowedExtensions.contains(ext);
  }

  void _showInvalidExtensionSnackBar(BuildContext context) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Only .png, .jpeg, and .svg files are allowed.'),
        backgroundColor: Colors.redAccent,
      ),
    );
  }

  Future<void> _pickFromCamera(BuildContext context) async {
    try {
      final picker = ImagePicker();
      final XFile? photo = await picker.pickImage(source: ImageSource.camera, imageQuality: 85);
      if (photo == null) return;
      if (!_isAllowedFile(photo.path)) {
        if (context.mounted) _showInvalidExtensionSnackBar(context);
        return;
      }
      onAttachmentPicked?.call(photo.path, photo.name);
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not open camera: $e')),
        );
      }
    }
  }

  Future<void> _pickFromUpload(BuildContext context) async {
    try {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: const ['png', 'jpeg', 'svg'],
      );
      if (result == null || result.files.isEmpty) return;
      final file = result.files.first;
      final path = file.path;
      if (path == null || path.isEmpty) return;
      if (!_isAllowedFile(path)) {
        if (context.mounted) _showInvalidExtensionSnackBar(context);
        return;
      }
      onAttachmentPicked?.call(path, file.name);
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not pick file: $e')),
        );
      }
    }
  }

  void _openAttachSheet(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                ListTile(
                  leading: const CircleAvatar(
                    backgroundColor: Color(0xFFEDE7F6),
                    child: Icon(Icons.camera_alt_outlined, color: Color(0xFF4A148C)),
                  ),
                  title: const Text('Camera', style: TextStyle(fontWeight: FontWeight.w600)),
                  subtitle: const Text('Take a photo (png, jpeg)'),
                  onTap: () {
                    Navigator.pop(ctx);
                    _pickFromCamera(context);
                  },
                ),
                ListTile(
                  leading: const CircleAvatar(
                    backgroundColor: Color(0xFFEDE7F6),
                    child: Icon(Icons.upload_file_outlined, color: Color(0xFF4A148C)),
                  ),
                  title: const Text('Upload', style: TextStyle(fontWeight: FontWeight.w600)),
                  subtitle: const Text('Choose .png, .jpeg, or .svg file'),
                  onTap: () {
                    Navigator.pop(ctx);
                    _pickFromUpload(context);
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
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(top: BorderSide(color: Color(0xFFECEBF2))),
      ),
      child: Row(
        children: [
          Expanded(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
              decoration: BoxDecoration(
                color: const Color(0xFFF4F3F8),
                borderRadius: BorderRadius.circular(26),
              ),
              child: Row(
                children: [
                  GestureDetector(
                    onTap: () => _openAttachSheet(context),
                    child: Container(
                      width: 34,
                      height: 34,
                      decoration: const BoxDecoration(
                        color: Color(0xFFE9E6F2),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.attach_file_rounded,
                        color: Color(0xFF4A4A5A),
                        size: 18,
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: TextField(
                      controller: controller,
                      minLines: 1,
                      maxLines: 4,
                      textCapitalization: TextCapitalization.sentences,
                      textInputAction: TextInputAction.send,
                      onSubmitted: (_) => onSend(),
                      decoration: const InputDecoration(
                        hintText: 'Type a message...',
                        hintStyle: TextStyle(color: Color(0xFF7B768C), fontSize: 14),
                        border: InputBorder.none,
                        isDense: true,
                        contentPadding: EdgeInsets.symmetric(vertical: 10),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(width: 10),
          GestureDetector(
            onTap: isSending ? null : onSend,
            child: Container(
              width: 44,
              height: 44,
              decoration: const BoxDecoration(
                color: Color(0xFF4A148C),
                shape: BoxShape.circle,
              ),
              child: Center(
                child: isSending
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                      )
                    : const Icon(Icons.send_rounded, color: Colors.white, size: 20),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
