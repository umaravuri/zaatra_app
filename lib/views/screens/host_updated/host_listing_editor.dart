import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../../../models/host_property_inventory.dart';
import '../../../services/host_api_service.dart';
import '../../../services/host_listing_service.dart';

class HostListingEditor extends StatefulWidget {
  final HostListing listing;
  final Json property;
  const HostListingEditor(
      {super.key, required this.listing, required this.property});
  @override
  State<HostListingEditor> createState() => _HostListingEditorState();
}

class _HostListingEditorState extends State<HostListingEditor> {
  final changes = <String, dynamic>{};
  final form = GlobalKey<FormState>();
  bool busy = false;
  String? error;
  List<String> categories = [];
  dynamic value(String key) =>
      changes.containsKey(key) ? changes[key] : widget.property[key];
  void change(String key, dynamic next) => setState(() {
        if (jsonEncode(widget.property[key]) == jsonEncode(next)) {
          changes.remove(key);
        } else {
          changes[key] = next;
        }
      });

  @override
  void initState() {
    super.initState();
    _categories();
  }

  Future<void> _categories() async {
    final result = await HostApiService.getPropertiesMetadata();
    final options = result['metadata']?['categories'];
    if (mounted && options is List) {
      setState(() => categories = options
          .whereType<Map>()
          .map((c) => c['name'])
          .whereType<String>()
          .toSet()
          .toList());
    }
  }

  Future<void> photos() async {
    if (busy) return;
    setState(() => busy = true);
    try {
      final files = await ImagePicker().pickMultiImage();
      if (files.isEmpty) return;
      final response = await HostApiService.uploadPropertyPhotos(
          files: files, propertyId: widget.listing.id);
      if (response['success'] != true || response['photos'] is! List) {
        throw StateError('upload');
      }
      if (mounted) {
        change('images',
            [...?value('images') as List?, ...response['photos'] as List]);
      }
    } catch (_) {
      if (mounted) setState(() => error = 'Could not upload photos.');
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> save() async {
    if (busy || !form.currentState!.validate() || changes.isEmpty) return;
    setState(() {
      busy = true;
      error = null;
    });
    try {
      final latest = await HostListingService.details(widget.listing);
      if (changes.keys.any((key) =>
          jsonEncode(latest[key]) != jsonEncode(widget.property[key]))) {
        if (mounted) {
          setState(() => error =
              'These details changed on the server. Reopen the editor to review them.');
        }
        return;
      }
      final saved =
          await HostListingService.update(widget.listing, Map.of(changes));
      if (changes.keys
          .any((key) => jsonEncode(saved[key]) != jsonEncode(changes[key]))) {
        throw StateError('Unconfirmed change');
      }
      if (mounted) Navigator.pop(context, true);
    } catch (_) {
      if (mounted) {
        setState(() => error =
            'Save could not be confirmed. Refresh the listing before retrying.');
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final pet = value('petPolicy');
    final provisions = value('facilityProvisioning');
    final images = value('images');
    return PopScope(
        canPop: !busy,
        child: Scaffold(
            appBar: AppBar(title: const Text('Edit property')),
            body: AbsorbPointer(
                absorbing: busy,
                child: Form(
                    key: form,
                    child:
                        ListView(padding: const EdgeInsets.all(16), children: [
                      for (final entry in {
                        'title': 'Property name',
                        'address': 'Address',
                        'location': 'Location'
                      }.entries)
                        if (widget.property[entry.key] is String)
                          TextFormField(
                              initialValue: widget.property[entry.key],
                              decoration:
                                  InputDecoration(labelText: entry.value),
                              onChanged: (v) => change(entry.key, v.trim()),
                              validator: (v) => entry.key == 'title' &&
                                      (v ?? '').trim().isEmpty
                                  ? 'Enter a property name'
                                  : null),
                      if (categories.contains(value('type')))
                        DropdownButtonFormField<String>(
                            initialValue: value('type'),
                            decoration:
                                const InputDecoration(labelText: 'Category'),
                            items: [
                              for (final type in categories)
                                DropdownMenuItem(value: type, child: Text(type))
                            ],
                            onChanged: (v) => change('type', v)),
                      for (final entry in {
                        'servesBreakfast': 'Serves breakfast',
                        'allowsChildren': 'Allows children'
                      }.entries)
                        if (value(entry.key) is bool)
                          SwitchListTile(
                              title: Text(entry.value),
                              value: value(entry.key),
                              onChanged: (v) => change(entry.key, v)),
                      for (final entry in {
                        'languagesSpoken': 'Languages, one per line',
                        'facilities': 'Facilities, one per line'
                      }.entries)
                        if (widget.property[entry.key] is List)
                          TextFormField(
                              initialValue: (widget.property[entry.key] as List)
                                  .join('\n'),
                              maxLines: null,
                              decoration:
                                  InputDecoration(labelText: entry.value),
                              onChanged: (v) => change(
                                  entry.key,
                                  v
                                      .split('\n')
                                      .map((s) => s.trim())
                                      .where((s) => s.isNotEmpty)
                                      .toSet()
                                      .toList())),
                      if (provisions is List)
                        for (final (i, row) in provisions.indexed)
                          if (row is Json &&
                              ['Included', 'Extra Charge', 'On Request']
                                  .contains(row['provisionType'])) ...[
                            DropdownButtonFormField<String>(
                                initialValue: row['provisionType'],
                                decoration: InputDecoration(
                                    labelText: row['facility'] as String?),
                                items: [
                                  for (final option in [
                                    'Included',
                                    'Extra Charge',
                                    'On Request'
                                  ])
                                    DropdownMenuItem(
                                        value: option, child: Text(option))
                                ],
                                onChanged: (v) =>
                                    change('facilityProvisioning', [
                                      ...provisions.take(i),
                                      {...row, 'provisionType': v},
                                      ...provisions.skip(i + 1)
                                    ])),
                            if (row['provisionType'] == 'Extra Charge')
                              TextFormField(
                                  key: ValueKey('charge-$i'),
                                  initialValue: row['extraCharge']?.toString(),
                                  decoration: const InputDecoration(
                                      labelText: 'Extra charge'),
                                  keyboardType: TextInputType.number,
                                  validator: (v) =>
                                      (num.tryParse(v ?? '') ?? -1) < 0
                                          ? 'Enter a valid charge'
                                          : null,
                                  onChanged: (v) =>
                                      change('facilityProvisioning', [
                                        ...provisions.take(i),
                                        {
                                          ...row,
                                          'extraCharge': num.tryParse(v)
                                        },
                                        ...provisions.skip(i + 1)
                                      ])),
                          ],
                      if (pet is Json)
                        for (final entry in {
                          'allowed': ['yes', 'upon_request', 'no'],
                          'charges': ['free', 'charges_apply']
                        }.entries)
                          if (entry.value.contains(pet[entry.key]))
                            DropdownButtonFormField<String>(
                                initialValue: pet[entry.key],
                                decoration: InputDecoration(
                                    labelText: 'Pets — ${entry.key}'),
                                items: [
                                  for (final option in entry.value)
                                    DropdownMenuItem(
                                        value: option,
                                        child:
                                            Text(option.replaceAll('_', ' ')))
                                ],
                                onChanged: (v) => change(
                                    'petPolicy', {...pet, entry.key: v})),
                      if (pet is Json && pet['charges'] == 'charges_apply')
                        TextFormField(
                            initialValue: pet['feeAmount']?.toString(),
                            decoration:
                                const InputDecoration(labelText: 'Pet fee'),
                            keyboardType: TextInputType.number,
                            validator: (v) => (num.tryParse(v ?? '') ?? -1) < 0
                                ? 'Enter a valid fee'
                                : null,
                            onChanged: (v) => change('petPolicy',
                                {...pet, 'feeAmount': num.tryParse(v)})),
                      if (images is List) ...[
                        for (final (i, path) in images.indexed)
                          ListTile(
                              title: Text('Property photo ${i + 1}'),
                              subtitle: Text(path.toString()),
                              trailing: IconButton(
                                  tooltip: 'Remove photo',
                                  onPressed: images.length <= 1
                                      ? null
                                      : () => change('images', [
                                            ...images.take(i),
                                            ...images.skip(i + 1)
                                          ]),
                                  icon:
                                      const Icon(Icons.remove_circle_outline))),
                        TextButton(
                            onPressed: photos,
                            child: const Text('Add property photos')),
                      ],
                      if (error != null) Text(error!),
                      if (busy) const LinearProgressIndicator(),
                      FilledButton(
                          onPressed: changes.isEmpty || busy ? null : save,
                          child: const Text('Save changes')),
                    ])))));
  }
}
