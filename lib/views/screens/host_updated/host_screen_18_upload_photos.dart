import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:image_picker/image_picker.dart';
import '../../../models/host_updated_property_draft_model.dart';
import '../../../services/host_api_service.dart';
import 'widgets/host_components.dart';
import 'widgets/host_form_widgets.dart' show showHostError;
import 'widgets/host_form_widgets.dart';


/// Figma: frame 1228744489 (node 1:243)
class HostScreen18UploadPhotos extends StatefulWidget {
  final HostUpdatedPropertyDraft draft;
  final int? editIndex;
  final Map<String, dynamic> draftSummary;
  final Future<String> Function(Map<String, dynamic>) createUnit;
  final Map<String, dynamic>? unitData;

  const HostScreen18UploadPhotos({
    super.key,
    required this.draft,
    this.unitData,
    this.editIndex,
    this.draftSummary = const {},
    this.createUnit = HostApiService.createStayUnit,
  });

  @override
  State<HostScreen18UploadPhotos> createState() => _HostScreen18UploadPhotosState();
}

class _HostScreen18UploadPhotosState extends State<HostScreen18UploadPhotos> {
  late HostUpdatedPropertyDraft _draft;
  final Map<XFile, String> _uploaded = {};
  bool _unconfirmed = false;

  final List<XFile> _pickedFiles = [];
  final ImagePicker _picker = ImagePicker();
  bool _isUploading = false;

  @override
  void initState() {
    super.initState();
    _draft = widget.draft;
  }

  Future<void> _pickImages() async {
    try {
      final List<XFile> images = await _picker.pickMultiImage();
      if (mounted && !_isUploading && !_unconfirmed && images.isNotEmpty) {
        setState(() {
          _pickedFiles.addAll(images);
        });
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not open gallery: $e')),
      );
    }
  }

  void _removePicked(int index) {
    if (_isUploading || _unconfirmed) return;
    setState(() => _uploaded.remove(_pickedFiles.removeAt(index)));
  }

  Future<void> _onPublish() async {
    if (_isUploading) return;
    if (_unconfirmed) {
      Navigator.pop(context, _draft);
      return;
    }
    final unit = widget.unitData;
    if (unit == null || unit['listingPurpose'] != 'stay' ||
        _draft.propertyId.isEmpty || unit['propertyId'] != _draft.propertyId) {
      showHostError(context, 'Complete the stay details for a saved property first.');
      return;
    }
    setState(() => _isUploading = true);
    try {
      final pending = _pickedFiles.where((file) => !_uploaded.containsKey(file)).toList();
      if (pending.isNotEmpty) {
        final paths = await HostApiService.uploadStayPhotos(pending);
        if (!mounted) return;
        for (var i = 0; i < pending.length; i++) {
          _uploaded[pending[i]] = paths[i];
        }
      }
      final photos = _pickedFiles.map((file) => _uploaded[file]!).toList();
      final unitId = await widget.createUnit({...unit, 'photos': photos});
      if (!mounted) return;
      final updated = [..._draft.units];
      final saved = {...widget.draftSummary, 'unitId': unitId, 'photos': photos};
      final index = widget.editIndex;
      if (index == null) {
        updated.add(saved);
      } else {
        updated[index] = saved;
      }
      Navigator.pop(context, _draft.copyWith(units: updated));
    } on UnconfirmedStayCreation {
      if (!mounted) return;
      setState(() => _unconfirmed = true);
      showHostError(context, 'The save could not be confirmed. Check saved units before adding this room again.');
    } catch (error) {
      if (mounted) showHostError(context, error is StateError ? error.message : 'Room photos could not be uploaded. Please retry.');
    } finally {
      if (mounted) setState(() => _isUploading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(canPop: !_isUploading && !_unconfirmed, child: Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Stack(
          fit: StackFit.expand,
          children: [
            const HostBackgroundGraphic(),

            Column(
              children: [
                HostTopBar(
                  title: 'Upload Photos',
                  onBack: () { if (!_isUploading) Navigator.pop(context, _unconfirmed ? _draft : null); },
                ),
                Expanded(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.symmetric(horizontal: 20.0, vertical: 8.0),
                    child: Column(
                      children: [
                        const SizedBox(height: 8),
                        GridView(
                          shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: 2,
                            crossAxisSpacing: 14,
                            mainAxisSpacing: 14,
                            childAspectRatio: 1.55,
                          ),
                          children: [
                            // 1. Picked images from gallery
                            ..._pickedFiles.asMap().entries.map((entry) {
                              final index = entry.key;
                              final file = entry.value;
                              return Stack(
                                fit: StackFit.expand,
                                children: [
                                  ClipRRect(
                                    borderRadius: BorderRadius.circular(12),
                                    child: kIsWeb
                                        ? Image.network(file.path, fit: BoxFit.cover)
                                        : Image.file(File(file.path), fit: BoxFit.cover),
                                  ),
                                  Positioned(
                                    right: 6,
                                    top: 6,
                                    child: InkWell(
                                      onTap: () => _removePicked(index),
                                      child: Container(
                                        padding: const EdgeInsets.all(4),
                                        decoration: const BoxDecoration(
                                          color: Colors.black54,
                                          shape: BoxShape.circle,
                                        ),
                                        child: const Icon(Icons.close, size: 14, color: Colors.white),
                                      ),
                                    ),
                                  ),
                                ],
                              );
                           }),

                            // 3. Dashed "+ Add Photos" button matching 1.png
                            InkWell(
                              onTap: _isUploading || _unconfirmed ? null : _pickImages,
                              borderRadius: BorderRadius.circular(12),
                              child: Container(
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(
                                    color: const Color(0xFF5E42C2),
                                    width: 1.5,
                                    style: BorderStyle.solid,
                                  ),
                                ),
                                child: Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    const Icon(
                                      Icons.add,
                                      color: Color(0xFF5E42C2),
                                      size: 26,
                                    ),
                                    const SizedBox(height: 6),
                                    Text(
                                      'Add Photos',
                                      style: GoogleFonts.poppins(
                                        fontSize: 13,
                                        fontWeight: FontWeight.w600,
                                        color: const Color(0xFF5E42C2),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 32),
                      ],
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.all(20.0),
                  child: HostBottomButton(
                    text: _isUploading ? 'Saving room…' : (_unconfirmed ? 'Check saved units' : 'Save room'),
                    onPressed: _isUploading ? null : _onPublish,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    ));
  }
}

