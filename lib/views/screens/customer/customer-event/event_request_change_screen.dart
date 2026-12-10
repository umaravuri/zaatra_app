// Figma: 1:2950 (Request change)
import 'package:flutter/material.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../services/event_api_service.dart';
import '../../../widgets/custom_button.dart';

/// Request Change (Screen 8) backed by `POST /api/bookings/event/:id/request-change`.
class EventRequestChangeScreen extends StatefulWidget {
  final String bookingId;
  final Map<String, dynamic> initialSummary;

  const EventRequestChangeScreen({
    super.key,
    required this.bookingId,
    this.initialSummary = const {},
  });

  @override
  State<EventRequestChangeScreen> createState() =>
      _EventRequestChangeScreenState();
}

class _EventRequestChangeScreenState extends State<EventRequestChangeScreen> {
  late final TextEditingController _guests;
  late final TextEditingController _vegPlates;
  late final TextEditingController _nonVegPlates;
  final _message = TextEditingController();
  bool _decorationIncluded = false;
  bool _djSoundIncluded = false;
  bool _submitting = false;

  @override
  void initState() {
    super.initState();
    _guests = TextEditingController(
        text: (widget.initialSummary['guests'] ?? 300).toString());
    _vegPlates = TextEditingController(
        text: (widget.initialSummary['vegPlates'] ?? 300).toString());
    _nonVegPlates = TextEditingController(
        text: (widget.initialSummary['nonVegPlates'] ?? 0).toString());
    _decorationIncluded =
        widget.initialSummary['decorationIncluded'] == true;
    _djSoundIncluded = widget.initialSummary['djSoundIncluded'] == true;
  }

  @override
  void dispose() {
    _guests.dispose();
    _vegPlates.dispose();
    _nonVegPlates.dispose();
    _message.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    setState(() => _submitting = true);
    try {
      await EventApiService.requestChange(widget.bookingId, {
        'guests': int.tryParse(_guests.text.trim()) ?? 300,
        'vegPlates': int.tryParse(_vegPlates.text.trim()) ?? 0,
        'nonVegPlates': int.tryParse(_nonVegPlates.text.trim()) ?? 0,
        'decorationIncluded': _decorationIncluded,
        'djSoundIncluded': _djSoundIncluded,
        'message': _message.text.trim(),
      });
      if (!mounted) return;
      Navigator.pop(context, true);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.toString().replaceFirst('Exception: ', ''))),
      );
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        title: const Text('Request Change',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _numField(_guests, 'Guests'),
          _numField(_vegPlates, 'Veg Plates'),
          _numField(_nonVegPlates, 'Non-Veg Plates'),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Include Decoration'),
            value: _decorationIncluded,
            onChanged: (v) => setState(() => _decorationIncluded = v),
          ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Include DJ & Sound'),
            value: _djSoundIncluded,
            onChanged: (v) => setState(() => _djSoundIncluded = v),
          ),
          const SizedBox(height: 8),
          TextField(
            controller: _message,
            maxLines: 3,
            decoration: InputDecoration(
              labelText: 'Note to Host',
              border:
                  OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
            ),
          ),
          const SizedBox(height: 20),
          CustomButton(
            text: _submitting ? 'Sending...' : 'Send Change Request',
            onPressed: _submitting ? () {} : _submit,
          ),
        ],
      ),
    );
  }

  Widget _numField(TextEditingController ctrl, String label) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: TextField(
        controller: ctrl,
        keyboardType: TextInputType.number,
        decoration: InputDecoration(
          labelText: label,
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
        ),
      ),
    );
  }
}
