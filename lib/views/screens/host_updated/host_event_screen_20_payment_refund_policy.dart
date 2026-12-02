import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../../../services/host_api_service.dart';
import '../../../models/host_event_unit.dart';
import '../../../models/host_updated_property_draft_model.dart';
import 'widgets/host_form_widgets.dart';

/// non-refundable plan, payment and refund policy, property
/// rules and safety & security. This is the last event step: it saves the unit.
/// Figma: frame 1228744530 (node 1:3991)
class HostEventScreen20PaymentRefundPolicy extends StatefulWidget {
  final HostUpdatedPropertyDraft draft;
  final Map<String, dynamic> eventData;

  const HostEventScreen20PaymentRefundPolicy({
    super.key,
    required this.draft,
    required this.eventData,
  });

  @override
  State<HostEventScreen20PaymentRefundPolicy> createState() =>
      _HostEventScreen20PaymentRefundPolicyState();
}

class _HostEventScreen20PaymentRefundPolicyState
    extends State<HostEventScreen20PaymentRefundPolicy> {
  static const _refundOptions = [
    'Advance amount can be refunded with cancellation fee',
    'Advance amount cannot be refundable',
  ];

  final _nonRefundableConditions = TextEditingController();
  final _paymentRefundConditions = TextEditingController();
  final _propertyRules = TextEditingController();
  final _safetySecurity = TextEditingController();

  String _refund = '';

  @override
  void dispose() {
    _nonRefundableConditions.dispose();
    _paymentRefundConditions.dispose();
    _propertyRules.dispose();
    _safetySecurity.dispose();
    super.dispose();
  }

  final _photos = <String>[];
  bool _uploading = false;

  Future<void> _addPhotos() async {
    if (_uploading || _saving || _uncertain) return;
    setState(() => _uploading = true);
    try {
      final images = await ImagePicker().pickMultiImage();
      if (images.isEmpty || !mounted) return;
      final paths = await HostApiService.uploadUnitPhotos(images);
      if (mounted) setState(() => _photos.addAll(paths));
    } catch (_) {
      if (mounted) showHostError(context, 'Venue photos could not be uploaded.');
    } finally {
      if (mounted) setState(() => _uploading = false);
    }
  }

  bool _saving = false;
  bool _uncertain = false;

  Future<void> _onSaveUnit() async {
    if (_saving) return;
    if (_uncertain) { Navigator.pop(context, widget.draft); return; }
    if (_uploading) return;
    if (_refund.isEmpty) {
      return showHostError(context, 'Select a refund option for the non-refundable rate plan');
    }

    // Everything collected across the event steps becomes one unit.
    final eventUnit = <String, dynamic>{
      'purpose': 'Events Booking',
      ...widget.eventData,
      'photos': [...?((widget.eventData['photos'] as List?)?.whereType<String>()), ..._photos],
      'nonRefundablePlan': {
        'option': _refund,
        'conditions': _nonRefundableConditions.text.trim(),
      },
      'paymentRefundConditions': _paymentRefundConditions.text.trim(),
      'propertyRules': _propertyRules.text.trim(),
      'safetySecurity': _safetySecurity.text.trim(),
    };

    setState(() => _saving = true);
    try {
      final payload = HostEventUnitDraft(widget.draft.propertyId, eventUnit).toRequest();
      final id = await HostApiService.createEventUnit(payload);
      if (!mounted) return;
      final updated = [...widget.draft.units, {...eventUnit, 'unitId':id}];
      Navigator.pop(context, widget.draft.copyWith(units:updated));
    } on UnconfirmedEventCreation {
      if (!mounted) return;
      setState(() => _uncertain = true);
      showHostError(context,'Save could not be confirmed. Check the unit inventory before adding this venue again.');
    } catch (_) {
      if (mounted) showHostError(context,'Could not save the venue. Check your property, session and event details.');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(canPop: !_saving && !_uncertain, child: AbsorbPointer(absorbing:_saving, child: HostFormPage(
      onBack: () { if (!_saving) Navigator.pop(context,_uncertain ? widget.draft : null); },
      title: 'Policies',
      buttonText: _uncertain ? 'Check saved units' : _saving ? 'Saving venue…' : 'Save Event Unit',
      onContinue: _onSaveUnit,
      children: [
        TextButton.icon(onPressed: _uploading ? null : _addPhotos, icon: const Icon(Icons.add_a_photo),
          label:Text(_uploading ? 'Uploading venue photos…' : 'Add venue photos')),
        if (_photos.isNotEmpty) Text('${_photos.length} venue photos uploaded'),
        HostSingleChoice(
          question: 'Non - refundable rate plan',
          options: _refundOptions,
          selected: _refund,
          onChanged: (v) => setState(() => _refund = v),
        ),
        const SizedBox(height: 8),
        HostTextField(
          controller: _nonRefundableConditions,
          hint: 'Specify any conditions',
          maxLines: 2,
        ),
        const HostQuestion('Payment and refund policy', topSpace: 28),
        HostTextField(
          controller: _paymentRefundConditions,
          hint: 'Specify any conditions',
          maxLines: 3,
        ),
        const HostQuestion('Property rules', topSpace: 28),
        HostTextField(controller: _propertyRules, hint: 'Enter property rules', maxLines: 3),
        const HostQuestion('Safety & security', topSpace: 28),
        HostTextField(
          controller: _safetySecurity,
          hint: 'Specify Safety & security conditions',
          maxLines: 3,
        ),
      ],
    )));
  }
}

