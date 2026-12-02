import 'package:flutter/material.dart';
import '../../../models/host_property_inventory.dart';
import '../../../models/host_updated_property_draft_model.dart';
import '../../../services/api_service.dart';
import '../../../services/host_listing_service.dart';
import 'host_listing_editor.dart';
import 'host_screen_16_unit_type.dart';
import 'widgets/host_inventory_section.dart';

class HostListingDetails extends StatefulWidget {
  final HostListing listing;
  final int revision;
  final Future<void> Function() refresh;
  const HostListingDetails(
      {super.key,
      required this.listing,
      required this.revision,
      required this.refresh});
  @override
  State<HostListingDetails> createState() => _HostListingDetailsState();
}

class _HostListingDetailsState extends State<HostListingDetails> {
  late Future<Json> details;
  bool opening = false;
  String? expectedUnit;
  @override
  void initState() {
    super.initState();
    details = HostListingService.details(widget.listing);
  }

  @override
  void didUpdateWidget(HostListingDetails old) {
    super.didUpdateWidget(old);
    if (old.revision != widget.revision ||
        old.listing.id != widget.listing.id) {
      details = HostListingService.details(widget.listing);
      if (old.listing.id != widget.listing.id) expectedUnit = null;
    }
  }

  Future<void> open(Json property, bool edit) async {
    if (opening) return;
    setState(() => opening = true);
    try {
      if (edit) {
        await Navigator.push(
            context,
            MaterialPageRoute(
                builder: (_) => HostListingEditor(
                    listing: widget.listing, property: property)));
      } else {
        final result = await Navigator.push<HostUpdatedPropertyDraft>(
            context,
            MaterialPageRoute(
                builder: (_) => HostScreen16UnitType(
                    draft:
                        HostUpdatedPropertyDraft(propertyId: widget.listing.id),
                    returnToHub: true,
                    managingListing: true)));
        if (result?.propertyId == widget.listing.id &&
            result!.units.length == 1) {
          expectedUnit = result.units.single['unitId'] as String?;
        }
      }
      if (mounted) await widget.refresh();
    } finally {
      if (mounted) setState(() => opening = false);
    }
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<Json>(
      future: details,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return const LinearProgressIndicator();
        }
        if (snapshot.hasError || !snapshot.hasData) {
          return TextButton(
              onPressed: () => setState(
                  () => details = HostListingService.details(widget.listing)),
              child: const Text('Could not load property details. Retry'));
        }
        final p = snapshot.data!;
        final unitTypes = <String, String>{
          for (final u in (p['units'] as List? ?? []).whereType<Json>())
            if (u['unitId'] is String && u['listingPurpose'] is String)
              u['unitId']: u['listingPurpose']
        };
        return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text([p['title'], p['type'], p['status'] == 'pending' ? 'Pending Admin Verification' : p['status']]
              .whereType<String>()
              .join(' · ')),
          Text([p['address'], p['location'], p['city'], p['state']]
              .whereType<String>()
              .where((s) => s.isNotEmpty)
              .toSet()
              .join(', ')),
          for (final path in (p['images'] as List? ?? [])
              .whereType<String>()
              .where((s) => s.isNotEmpty))
            Image.network(
                Uri.parse(ApiService.serverBaseUrl).resolve(path).toString(),
                height: 100,
                errorBuilder: (_, __, ___) => const Text('Photo unavailable')),
          Wrap(children: [
            TextButton(
                onPressed: opening ? null : () => open(p, true),
                child: const Text('Edit property')),
            TextButton(
                onPressed: opening ? null : () => open(p, false),
                child: const Text('Add unit')),
          ]),
          HostInventorySection(
              propertyId: widget.listing.id,
              revision: widget.revision,
              unitTypes: unitTypes,
              expectedUnit: expectedUnit)
        ]);
      });
}
