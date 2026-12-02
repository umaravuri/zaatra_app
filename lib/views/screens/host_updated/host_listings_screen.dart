import 'package:flutter/material.dart';
import '../../../services/host_listing_service.dart';
import 'host_listing_details.dart';

class HostListingsScreen extends StatefulWidget {
  final Future<void> Function() onAdd;
  const HostListingsScreen({super.key, required this.onAdd});

  @override
  State<HostListingsScreen> createState() => _HostListingsScreenState();
}

class _HostListingsScreenState extends State<HostListingsScreen> {
  List<HostListing>? listings;
  bool busy = false;
  String? error;
  int revision = 0;
  final expanded = <String>{};
  final awaitingRefresh = <String>{};

  @override
  void initState() {
    super.initState();
    _refresh();
  }

  Future<void> _refresh() async {
    if (busy) return;
    setState(() {
      busy = true;
      error = null;
    });
    try {
      final result = await HostListingService.load();
      if (mounted) {
        setState(() {
          listings = result;
          awaitingRefresh.clear();
          revision++;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() => error =
            'Could not refresh listings. Check your connection and Host session.');
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> _changeStatus(HostListing listing, String action) async {
    if (busy || awaitingRefresh.contains(listing.id)) return;
    setState(() => busy = true);
    final confirmed = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
              title: Text('$action ${listing.title}?'),
              content: Text(listing.status == 'listed'
                  ? 'This will pause bookings for this property.'
                  : 'This will open the property for bookings.'),
              actions: [
                TextButton(
                    onPressed: () => Navigator.pop(context, false),
                    child: const Text('Cancel')),
                FilledButton(
                    onPressed: () => Navigator.pop(context, true),
                    child: Text(action)),
              ],
            ));
    if (!mounted) return;
    if (confirmed != true) {
      setState(() => busy = false);
      return;
    }
    awaitingRefresh.add(listing.id);
    String? warning;
    try {
      await HostListingService.changeAvailability(listing);
    } catch (_) {
      warning =
          'The status change could not be confirmed. Check the current listing status.';
    }
    if (!mounted) return;
    busy = false;
    await _refresh();
    if (mounted && warning != null) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(warning)));
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('Manage Listings'), actions: [
          IconButton(
              tooltip: 'Refresh listings',
              onPressed: busy ? null : _refresh,
              icon: const Icon(Icons.refresh)),
        ]),
        body: ListView(padding: const EdgeInsets.all(16), children: [
          OutlinedButton.icon(
              onPressed: busy
                  ? null
                  : () async {
                      await widget.onAdd();
                      if (mounted) await _refresh();
                    },
              icon: const Icon(Icons.add),
              label: const Text('Add property')),
          if (busy) const LinearProgressIndicator(),
          if (error != null) ...[
            Text(error!),
            TextButton(
                onPressed: busy ? null : _refresh, child: const Text('Retry'))
          ],
          if (listings?.isEmpty == true) const Text('No properties yet.'),
          for (final listing in listings ?? <HostListing>[])
            Card(
                child: ExpansionTile(
                    key: ValueKey(listing.id),
                    title: Text(listing.title),
                    initiallyExpanded: expanded.contains(listing.id),
                    onExpansionChanged: (open) => setState(() {
                          if (open) {
                            expanded.add(listing.id);
                          } else {
                            expanded.remove(listing.id);
                          }
                        }),
                    subtitle: Text([listing.type, listing.city, listing.status == 'pending' ? 'Pending Admin Verification' : listing.status]
                        .whereType<String>()
                        .join(' · ')),
                    childrenPadding: const EdgeInsets.all(16),
                    children: [
                  if (expanded.contains(listing.id))
                    HostListingDetails(
                        listing: listing,
                        revision: revision,
                        refresh: _refresh),
                  if (const ['listed', 'inactive']
                      .contains(listing.status))
                    Builder(builder: (_) {
                      final action = switch (listing.status) {
                        'listed' => 'Pause',
                        'inactive' => 'Reactivate',
                        _ => 'Reactivate'
                      };
                      return FilledButton(
                          onPressed:
                              busy || awaitingRefresh.contains(listing.id)
                                  ? null
                                  : () => _changeStatus(listing, action),
                          child: Text('$action listing'));
                    }),
                ])),
        ]),
      );
}
