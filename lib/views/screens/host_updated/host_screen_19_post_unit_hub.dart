import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../models/host_updated_property_draft_model.dart';
import 'widgets/host_components.dart';
import 'widgets/host_inventory_section.dart';
import '../../../services/host_api_service.dart';
import 'host_screen_17_unit_details.dart';
import 'host_screen_20_invoicing.dart';
import 'host_event_screen_11_event_types.dart';
import 'host_screen_16_unit_type.dart';

/// Figma: frame 1228744511 (node 1:1575)
class HostScreen19PostUnitHub extends StatefulWidget {
  final HostUpdatedPropertyDraft draft;
  final InventoryLoader loadInventory;

  const HostScreen19PostUnitHub({
    super.key,
    required this.draft,
    this.loadInventory = HostApiService.getPropertyInventory,
  });

  @override
  State<HostScreen19PostUnitHub> createState() => _HostScreen19PostUnitHubState();
}

class _HostScreen19PostUnitHubState extends State<HostScreen19PostUnitHub> {
  int _revision = 0;
  late HostUpdatedPropertyDraft _draft;

  @override
  void initState() {
    super.initState();
    _draft = widget.draft;
  }

  Future<void> _openUnit(Widget editor, {int? eventEditIndex}) async {
    final original = _draft;
    final result = await Navigator.push<HostUpdatedPropertyDraft>(context,
        MaterialPageRoute(builder: (_) => editor));
    if (!mounted || original.propertyId != _draft.propertyId) return;
    setState(() {
      _revision++;
      if (result == null) return;
      if (eventEditIndex != null && result.units.length == original.units.length + 1) {
        final units = [...original.units];
        units[eventEditIndex] = result.units.last;
        _draft = result.copyWith(units: units);
      } else {
        _draft = result;
      }
    });
  }

  void _editLocal(int index) {
    final unit = _draft.units[index];
    if (unit['purpose'] == 'Events Booking' || unit['venueType'] != null) {
      _openUnit(HostEventScreen11EventTypes(draft: _draft, initialEventData: unit), eventEditIndex: index);
    } else {
      _openUnit(HostScreen17UnitDetails(draft: _draft, currentUnit: unit, editIndex: index));
    }
  }

  void _onAddAnotherUnit() async {
    final selected = await showAddUnitTypeSelectionDialog(context);
    if (!mounted) return;
    if (selected == 'stay') {
      await _openUnit(HostScreen16UnitType(draft: _draft, returnToHub: true));
    } else if (selected == 'event') {
      await _openUnit(HostEventScreen11EventTypes(draft: _draft));
    }
  }

  Future<void> _deleteLocal(int index) async {
    final selected = _draft.units[index];
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete unit?'),
        content: const Text('Remove this unsaved unit from the draft?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          TextButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Delete')),
        ],
      ),
    );
    if (confirmed != true || !mounted || index >= _draft.units.length || !identical(selected, _draft.units[index])) return;
    setState(() {
      final updated = List<Map<String, dynamic>>.from(_draft.units)..removeAt(index);
      _draft = _draft.copyWith(units: updated);

    });
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Draft unit removed.')),
    );
  }

  void _onAddFinalDetails() async {
    final result = await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => HostScreen20Invoicing(draft: _draft),
      ),
    );
    if (result != null && result is HostUpdatedPropertyDraft && mounted) {
      setState(() {
        _draft = result;
      });
    }
  }

  @override
  void didUpdateWidget(HostScreen19PostUnitHub oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.draft.propertyId != oldWidget.draft.propertyId) {
      _draft = widget.draft;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Stack(
          fit: StackFit.expand,
          children: [
            const HostBackgroundGraphic(),
            Column(
          children: [
            HostTopBar(
              title: '',
              onBack: () => Navigator.pop(context, _draft),
            ),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(horizontal: 20.0, vertical: 4.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Step 1 Header
                    Text(
                      'Step 1',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                        color: const Color(0xFF1E1E24),
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Property Details',
                      style: TextStyle(
                        fontSize: 14,
                        color: const Color(0xFF6E6E82),
                      ),
                    ),
                    const SizedBox(height: 16),

                    _buildSummaryFieldStatic(label: 'Name', value: _draft.propertyName),
                    const SizedBox(height: 14),
                    _buildSummaryFieldStatic(
                      label: 'Address',
                      value: () {
                        final parts = [_draft.hNo, _draft.street, _draft.city, _draft.postalCode]
                            .where((s) => s.isNotEmpty)
                            .join(', ');
                        return parts.isNotEmpty ? parts : _draft.locationInput;
                      }(),
                    ),
                    const SizedBox(height: 14),
                    _buildSummaryFieldStatic(label: 'Facilities', value: _draft.facilities.join(', ')),
                    const SizedBox(height: 14),
                    _buildSummaryFieldStatic(label: 'Others', value: [_draft.servesBreakfast ? 'Breakfast served' : 'No breakfast', if (_draft.allowsPets.isNotEmpty) 'Pets: ${_draft.allowsPets}'].join(' · ')),
                    const SizedBox(height: 16),

                    // Step 1 Edit Button (full width gray pill matching 2.png)
                    SizedBox(
                      width: double.infinity,
                      height: 46,
                      child: ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFFE5E5EA),
                          elevation: 0,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                        onPressed: () => Navigator.pop(context, _draft),
                        child: Text(
                          'Edit',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            color: const Color(0xFF1E1E24),
                          ),
                        ),
                      ),
                    ),

                    const SizedBox(height: 28),

                    // Step 2 Header
                    Text(
                      'Step 2',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                        color: const Color(0xFF1E1E24),
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Room layouts, bed options and rate.',
                      style: TextStyle(
                        fontSize: 14,
                        color: const Color(0xFF6E6E82),
                      ),
                    ),
                    const SizedBox(height: 16),

                    HostInventorySection(propertyId: _draft.propertyId, revision: _revision, load: widget.loadInventory),
                    for (final entry in _draft.units.asMap().entries)
                      if (entry.value['unitId'] == null || entry.value['unitId'] == '')
                        Card(child: Column(children: [
                          ListTile(title: Text((entry.value['unitName'] ?? entry.value['roomName'] ?? entry.value['unitType'] ?? 'Unit').toString()), subtitle: const Text('Unsaved draft')),
                          Wrap(children: [
                            TextButton(onPressed: () => _editLocal(entry.key), child: const Text('Edit')),
                            TextButton(onPressed: () => _deleteLocal(entry.key), child: const Text('Delete')),
                          ]),
                        ])),
                    TextButton.icon(onPressed: _onAddAnotherUnit, icon: const Icon(Icons.add), label: const Text('Add Unit')),
                    const SizedBox(height: 24),
                    // Step 3 Header
                    Text(
                      'Step 3',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                        color: const Color(0xFF1E1E24),
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Setup Payment & invoice for bookings',
                      style: TextStyle(
                        fontSize: 14,
                        color: const Color(0xFF6E6E82),
                      ),
                    ),
                    const SizedBox(height: 16),

                    // Add final Details Button
                    SizedBox(
                      width: double.infinity,
                      height: 48,
                      child: ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFFE5E5EA),
                          elevation: 0,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                        onPressed: _onAddFinalDetails,
                        child: Text(
                          'Add final Details',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            color: const Color(0xFF1E1E24),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 40),
                  ],
                ),
              ),
            ),
          ],
        ),
          ],
        ),
      ),
    );
  }

  Widget _buildSummaryFieldStatic({
    required String label,
    required String value,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w500,
            color: const Color(0xFF2E2E38),
          ),
        ),
        const SizedBox(height: 6),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: const Color(0xFFE2E2EC)),
          ),
          child: Text(
            value.isNotEmpty ? value : 'Enter Here',
            style: TextStyle(
              fontSize: 14,
              color: const Color(0xFF333340),
            ),
            maxLines: 3,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    );
  }
}

