import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:image_picker/image_picker.dart';
import '../../../models/host_updated_property_draft_model.dart';
import '../../../services/api_service.dart';
import 'widgets/host_components.dart';
import 'widgets/host_inventory_section.dart';
import '../../../services/host_api_service.dart';
import 'host_screen_16_unit_type.dart';
import 'host_screen_20_invoicing.dart';

class HostScreen15PropertyHub extends StatefulWidget {
  final HostUpdatedPropertyDraft draft;
  final InventoryLoader loadInventory;

  const HostScreen15PropertyHub({
    super.key,
    required this.draft,
    this.loadInventory = HostApiService.getPropertyInventory,
  });

  @override
  State<HostScreen15PropertyHub> createState() => _HostScreen15PropertyHubState();
}

class _HostScreen15PropertyHubState extends State<HostScreen15PropertyHub> {
  int _revision = 0;
  late HostUpdatedPropertyDraft _draft;
  final ImagePicker _picker = ImagePicker();
  bool _uploadingPropertyPhotos = false;
  bool _checkingUnits = false;
  late TextEditingController _nameController;
  late TextEditingController _addressController;
  late TextEditingController _facilitiesController;
  late TextEditingController _othersController;



  @override
  void initState() {
    super.initState();
    _draft = widget.draft;
    _nameController = TextEditingController();
    _addressController = TextEditingController();
    _facilitiesController = TextEditingController();
    _othersController = TextEditingController();
    _updateFields();
  }

  void _updateFields() {
    _nameController.text = _draft.propertyName;
    final addressStr = [
      if (_draft.hNo.isNotEmpty) _draft.hNo,
      if (_draft.street.isNotEmpty) _draft.street,
      if (_draft.city.isNotEmpty) _draft.city,
      if (_draft.postalCode.isNotEmpty) _draft.postalCode,
    ].join(', ');
    _addressController.text = addressStr;
    _facilitiesController.text = _draft.facilities.join(', ');
    final petStr = _draft.allowsPets == 'yes' ? 'Pets allowed' : (_draft.allowsPets == 'upon_request' ? 'Pets on request' : 'No pets');
    final breakfastStr = _draft.servesBreakfast ? 'Breakfast served' : 'No breakfast';
    _othersController.text = '$breakfastStr • $petStr';
  }

  @override
  void dispose() {
    _nameController.dispose();
    _addressController.dispose();
    _facilitiesController.dispose();
    _othersController.dispose();
    super.dispose();
  }


  Future<void> _onAddPropertyPhotos() async {
    if (_uploadingPropertyPhotos) return;
    if (_draft.propertyId.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Save your property details first before uploading property photos.'),
          backgroundColor: Colors.redAccent,
        ),
      );
      return;
    }

    try {
      final picked = await _picker.pickMultiImage();
      if (picked.isEmpty || !mounted) return;
      setState(() => _uploadingPropertyPhotos = true);

      final uploadRes = await HostApiService.uploadPropertyPhotos(
        files: picked,
        propertyId: _draft.propertyId,
        hostPhone: _draft.hostPhone,
      );
      if (!mounted) return;

      if (uploadRes['success'] != true || uploadRes['photos'] is! List) {
        setState(() => _uploadingPropertyPhotos = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(uploadRes['message']?.toString() ?? 'Could not upload property photos.'),
            backgroundColor: Colors.redAccent,
          ),
        );
        return;
      }

      final uploadedPaths = List<String>.from(uploadRes['photos'] as List);
      final merged = [..._draft.propertyPhotos, ...uploadedPaths];
      final stepRes = await HostApiService.saveWizardStep(
        step: 14,
        propertyId: _draft.propertyId,
        hostPhone: _draft.hostPhone,
        payload: {'images': merged},
      );
      if (!mounted) return;
      setState(() => _uploadingPropertyPhotos = false);

      if (stepRes['success'] != true) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(stepRes['message']?.toString() ?? 'Photos uploaded, but could not attach to property.'),
            backgroundColor: Colors.redAccent,
          ),
        );
        return;
      }

      setState(() {
        _draft = _draft.copyWith(propertyPhotos: merged);
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('${uploadedPaths.length} property photo(s) saved!'),
          backgroundColor: const Color(0xFF2E7D32),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() => _uploadingPropertyPhotos = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not pick photos: $e'), backgroundColor: Colors.redAccent),
      );
    }
  }

  void _onAddUnitTapped() async {
    final updated = _draft.copyWith(
      propertyName: _nameController.text.trim(),
    );
    final result = await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => HostScreen16UnitType(draft: updated),
      ),
    );
    if (!mounted || updated.propertyId != _draft.propertyId) return;
    setState(() => _revision++);
    if (result is HostUpdatedPropertyDraft) {
      setState(() {
        _draft = result;
      });
    }
  }

  Future<void> _onProceedToStep3() async {
    if (_checkingUnits) return;

    var hasUnits = _draft.units.isNotEmpty;
    if (!hasUnits && _draft.propertyId.trim().isNotEmpty) {
      setState(() => _checkingUnits = true);
      try {
        final inventory = await widget.loadInventory(_draft.propertyId);
        hasUnits = inventory.unitsCount > 0 || inventory.units.isNotEmpty;
      } catch (_) {
        // Fall through to the empty-units guard below.
      } finally {
        if (mounted) {
          setState(() => _checkingUnits = false);
        }
      }
    }

    if (!mounted) return;
    if (!hasUnits) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please add at least one unit before proceeding to Step 3.'),
          backgroundColor: Colors.redAccent,
        ),
      );
      return;
    }

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => HostScreen20Invoicing(
          draft: _draft.copyWith(
            propertyName: _nameController.text.trim(),
          ),
        ),
      ),
    );
  }

  @override
  void didUpdateWidget(HostScreen15PropertyHub oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.draft.propertyId != oldWidget.draft.propertyId) {
      _draft = widget.draft;
      _updateFields();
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
              title: 'Property Setup Hub',
              onBack: () => Navigator.pop(context, _draft),
            ),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(horizontal: 20.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const SizedBox(height: 8),
                    Text(
                      'Step 1',
                      style: GoogleFonts.poppins(
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                        color: const Color(0xFF1E1E24),
                      ),
                    ),
                    Text(
                      'Property Details',
                      style: GoogleFonts.poppins(
                        fontSize: 14,
                        fontWeight: FontWeight.w400,
                        color: const Color(0xFF757585),
                      ),
                    ),
                    const SizedBox(height: 16),
                    _buildFieldSection(label: 'Name', controller: _nameController, hint: 'Enter Here'),
                    const SizedBox(height: 14),
                    _buildFieldSection(label: 'Address', controller: _addressController, hint: 'Select type'),
                    const SizedBox(height: 14),
                    _buildFieldSection(label: 'Facilities', controller: _facilitiesController, hint: 'Enter Location'),
                    const SizedBox(height: 14),
                    _buildFieldSection(label: 'Others', controller: _othersController, hint: 'Enter price'),
                    const SizedBox(height: 14),
                    _buildPropertyPhotosSection(),
                    const SizedBox(height: 24),

                    // Step 2
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Step 2',
                              style: GoogleFonts.poppins(
                                fontSize: 18,
                                fontWeight: FontWeight.w700,
                                color: const Color(0xFF1E1E24),
                              ),
                            ),
                            Text(
                              'Units',
                              style: GoogleFonts.poppins(
                                fontSize: 14,
                                fontWeight: FontWeight.w400,
                                color: const Color(0xFF757585),
                              ),
                            ),
                          ],
                        ),
                        InkWell(
                          onTap: _onAddUnitTapped,
                          borderRadius: BorderRadius.circular(20),
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                            decoration: BoxDecoration(
                              color: const Color(0xFF5E42C2),
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Row(
                              children: [
                                const Icon(Icons.add_circle_outline, color: Colors.white, size: 16),
                                const SizedBox(width: 6),
                                Text(
                                  'Add Unit',
                                  style: GoogleFonts.poppins(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w600,
                                    color: Colors.white,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: const Color(0xFFE5E4ED)),
                      ),
                      child: HostInventorySection(propertyId: _draft.propertyId, revision: _revision, load: widget.loadInventory),
                    ),
                    const SizedBox(height: 24),

                    // Step 3
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Step 3',
                              style: GoogleFonts.poppins(
                                fontSize: 18,
                                fontWeight: FontWeight.w700,
                                color: const Color(0xFF1E1E24),
                              ),
                            ),
                            Text(
                              'Final Step',
                              style: GoogleFonts.poppins(
                                fontSize: 14,
                                fontWeight: FontWeight.w400,
                                color: const Color(0xFF757585),
                              ),
                            ),
                          ],
                        ),
                        InkWell(
                          onTap: _onProceedToStep3,
                          borderRadius: BorderRadius.circular(20),
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                            decoration: BoxDecoration(
                              color: const Color(0xFF5E42C2),
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Row(
                              children: [
                                const Icon(Icons.add_circle_outline, color: Colors.white, size: 16),
                                const SizedBox(width: 6),
                                Text(
                                  'Add Details',
                                  style: GoogleFonts.poppins(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w600,
                                    color: Colors.white,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: const Color(0xFFE5E4ED)),
                      ),
                      child: Text(
                        'Set up payments and invoicing for bookings.',
                        style: GoogleFonts.poppins(
                          fontSize: 14,
                          color: const Color(0xFFA0A0B2),
                        ),
                      ),
                    ),
                    const SizedBox(height: 32),
                  ],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(20.0),
              child: HostBottomButton(
                text: 'Complete & Publish Listing',
                onPressed: _onProceedToStep3,
              ),
            ),
          ],
        ),
          ],
        ),
      ),
    );
  }

  Widget _buildPropertyPhotosSection() {
    final photos = _draft.propertyPhotos;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'Property Photos (${photos.length})',
              style: GoogleFonts.poppins(
                fontSize: 13,
                fontWeight: FontWeight.w500,
                color: const Color(0xFF1E1E24),
              ),
            ),
            TextButton.icon(
              onPressed: _uploadingPropertyPhotos ? null : _onAddPropertyPhotos,
              icon: _uploadingPropertyPhotos
                  ? const SizedBox(
                      width: 14,
                      height: 14,
                      child: CircularProgressIndicator(strokeWidth: 2, color: Color(0xFF5E42C2)),
                    )
                  : const Icon(Icons.add_photo_alternate_outlined, size: 16, color: Color(0xFF5E42C2)),
              label: Text(
                _uploadingPropertyPhotos ? 'Uploading...' : 'Add Photos',
                style: GoogleFonts.poppins(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: const Color(0xFF5E42C2),
                ),
              ),
            ),
          ],
        ),
        if (photos.isNotEmpty) ...[
          const SizedBox(height: 8),
          SizedBox(
            height: 76,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: photos.length,
              separatorBuilder: (_, __) => const SizedBox(width: 8),
              itemBuilder: (_, idx) {
                final path = photos[idx];
                final url = path.startsWith('http') ? path : '${ApiService.serverBaseUrl}$path';
                return ClipRRect(
                  borderRadius: BorderRadius.circular(10),
                  child: Image.network(
                    url,
                    width: 96,
                    height: 76,
                    fit: BoxFit.cover,
                    errorBuilder: (_, __, ___) => Container(
                      width: 96,
                      height: 76,
                      color: const Color(0xFFF3F0FB),
                      child: const Icon(Icons.photo_outlined, color: Color(0xFF5E42C2)),
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildFieldSection({
    required String label,
    required TextEditingController controller,
    required String hint,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: GoogleFonts.poppins(
            fontSize: 14,
            fontWeight: FontWeight.w500,
            color: const Color(0xFF1E1E24),
          ),
        ),
        const SizedBox(height: 6),
        Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: const Color(0xFFE5E4ED)),
          ),
          child: TextField(
            controller: controller,
            style: GoogleFonts.poppins(
              fontSize: 14,
              color: const Color(0xFF1E1E24),
            ),
            decoration: InputDecoration(
              contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              hintText: hint,
              hintStyle: GoogleFonts.poppins(
                fontSize: 14,
                color: const Color(0xFFA0A0B2),
              ),
              border: InputBorder.none,
            ),
          ),
        ),
      ],
    );
  }
}
