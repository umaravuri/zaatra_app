import 'package:flutter/material.dart';
import '../../../../models/host_property_inventory.dart';
import '../../../../services/host_api_service.dart';

typedef InventoryLoader = Future<HostPropertyInventory> Function(String);

class HostInventorySection extends StatefulWidget {
  final String propertyId;
  final int revision;
  final InventoryLoader load;
  final Map<String, String>? unitTypes;
  final String? expectedUnit;
  const HostInventorySection(
      {super.key,
      required this.propertyId,
      required this.revision,
      this.unitTypes,
      this.expectedUnit,
      this.load = HostApiService.getPropertyInventory});

  @override
  State<HostInventorySection> createState() => _HostInventorySectionState();
}

class _HostInventorySectionState extends State<HostInventorySection> {
  HostPropertyInventory? inventory;
  bool loading = false;
  bool failed = false;
  int request = 0;

  @override
  void initState() {
    super.initState();
    _refresh();
  }

  @override
  void didUpdateWidget(HostInventorySection oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.propertyId != widget.propertyId ||
        oldWidget.revision != widget.revision) {
      if (oldWidget.propertyId != widget.propertyId) inventory = null;
      _refresh();
    }
  }

  Future<void> _refresh() async {
    final current = ++request;
    if (widget.propertyId.trim().isEmpty) return;
    setState(() {
      loading = true;
      failed = false;
    });
    try {
      final result = await widget.load(widget.propertyId);
      if (!mounted || current != request) return;
      setState(() {
        inventory = result;
        loading = false;
      });
    } catch (_) {
      if (!mounted || current != request) return;
      setState(() {
        failed = true;
        loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (widget.propertyId.trim().isEmpty) {
      return const Text(
          'Return to property setup and save the draft to load saved units.');
    }
    final result = inventory;
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      if (loading) const LinearProgressIndicator(),
      if (failed)
        const Text(
            'Could not refresh saved units. Check your connection and Host session.'),
      if (result != null) ...[
        Text(result.propertyName,
            style: Theme.of(context).textTheme.titleMedium),
        for (final stage in result.milestones)
          Text(
              '${stage.title} · ${stage.completed ? "Complete" : "Incomplete"}'),
        if (result.units.isEmpty) const Text('No saved units yet.'),
        if (widget.expectedUnit != null &&
            !result.units.any((u) => u.id == widget.expectedUnit))
          const Text(
              'The new unit is not visible in inventory yet. Refresh before adding it again.'),
        for (final group in widget.unitTypes == null
            ? ['all']
            : ['stay', 'event', 'unknown'])
          ..._group(result.units, group),
      ],
      TextButton.icon(
          onPressed: loading ? null : _refresh,
          icon: const Icon(Icons.refresh),
          label: Text(failed ? 'Retry' : 'Refresh')),
    ]);
  }

  List<Widget> _group(List<HostUnitSummary> units, String group) {
    final cards = units.where((unit) {
      final type = unit.purpose ?? widget.unitTypes?[unit.id];
      return group == 'all' ||
          (type == 'stay' || type == 'event' ? type : 'unknown') == group;
    }).toList();
    return [
      if (cards.isNotEmpty && group != 'all')
        Text({
          'stay': 'Stay units',
          'event': 'Event units',
          'unknown': 'Units with unspecified purpose'
        }[group]!),
      for (final unit in cards)
        Card(
            key: ValueKey(unit.id),
            child: ListTile(
                title: Text(unit.name),
                subtitle: Text(unit.details.join(' · ')))),
    ];
  }
}
