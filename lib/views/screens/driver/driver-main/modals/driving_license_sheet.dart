import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../../../../core/constants/app_colors.dart';
import '../../../../../services/driver_service.dart';
import '../widgets/driver_document_widgets.dart';
import '../widgets/driver_profile_sheet_shell.dart';

class DrivingLicenseSnapshot {
  const DrivingLicenseSnapshot({
    required this.licenseNumber,
    this.frontDocumentUrl,
  });

  final String licenseNumber;
  final String? frontDocumentUrl;
}

Future<void> showDrivingLicenseSheet({
  required BuildContext context,
  required ImagePicker imagePicker,
  required String driverPhone,
  required DrivingLicenseSnapshot initial,
  required void Function(String licenseNumber, Map<dynamic, dynamic>? serverLicense) onSaved,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.white,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (_) => _DrivingLicenseSheet(
      imagePicker: imagePicker,
      driverPhone: driverPhone,
      initial: initial,
      onSaved: onSaved,
    ),
  );
}

class _DrivingLicenseSheet extends StatefulWidget {
  const _DrivingLicenseSheet({
    required this.imagePicker,
    required this.driverPhone,
    required this.initial,
    required this.onSaved,
  });

  final ImagePicker imagePicker;
  final String driverPhone;
  final DrivingLicenseSnapshot initial;
  final void Function(String licenseNumber, Map<dynamic, dynamic>? serverLicense) onSaved;

  @override
  State<_DrivingLicenseSheet> createState() => _DrivingLicenseSheetState();
}

class _DrivingLicenseSheetState extends State<_DrivingLicenseSheet> {
  late final TextEditingController _numberCtrl;
  late String _licenseNumber;
  String? _dlFrontName;
  dynamic _dlFrontFile;
  bool _isEditing = false;
  bool _isSubmitting = false;

  @override
  void initState() {
    super.initState();
    _licenseNumber = widget.initial.licenseNumber;
    _numberCtrl = TextEditingController(
      text: _licenseNumber == '-' ? '' : _licenseNumber,
    );
  }

  @override
  void dispose() {
    _numberCtrl.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final num = _numberCtrl.text.trim();
    if (num.isEmpty) {
      showDriverSnackBar(context, 'Please enter your license number.');
      return;
    }

    setState(() => _isSubmitting = true);
    final res = await DriverService.updateDrivingLicenseInfo(
      licenseNumber: num,
      licenseFrontFile: _dlFrontFile,
    );
    if (!mounted) return;
    setState(() => _isSubmitting = false);

    if (res['success'] == true) {
      final serverLicense =
          res['drivingLicense'] is Map ? res['drivingLicense'] as Map : null;
      setState(() {
        _licenseNumber = num;
        _isEditing = false;
      });
      widget.onSaved(num, serverLicense);

      final prefs = await SharedPreferences.getInstance();
      final cd = widget.driverPhone.replaceAll(RegExp(r'[^0-9]'), '');
      await prefs.setString('driver_license_$cd', num);

      if (!mounted) return;
      showDriverSnackBar(
        context,
        'Driving License updated successfully! 🎉',
        backgroundColor: AppColors.success,
        duration: const Duration(seconds: 2),
      );
    } else {
      showDriverSnackBar(
        context,
        res['message']?.toString() ?? 'Failed to update license information.',
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final hasFront = _dlFrontFile != null ||
        (widget.initial.frontDocumentUrl != null &&
            widget.initial.frontDocumentUrl!.isNotEmpty);

    return ProfileSheetShell(
      icon: Icons.description_rounded,
      title: _isEditing ? 'Edit Driving License' : 'Driving License',
      isEditing: _isEditing,
      children: _isEditing
          ? [
              ProfileModalTextField(
                label: 'License Number',
                controller: _numberCtrl,
                icon: Icons.description_outlined,
              ),
              const SizedBox(height: 8),
              const Text(
                'Upload Documents',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.bold,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 8),
              DriverDocumentUploadBox(
                title: 'Driving License (Front)',
                subtitle: 'Upload front photo of license (Max: 3 MB)',
                fileName: _dlFrontName,
                onView: hasFront
                    ? () => showDriverDocumentPreviewDialog(
                          context,
                          'Driving License (Front)',
                          url: widget.initial.frontDocumentUrl,
                          localFile: _dlFrontFile,
                        )
                    : null,
                onPick: () => showDriverDocumentSourcePicker(
                  context: context,
                  imagePicker: widget.imagePicker,
                  title: 'Upload DL (Front)',
                  onSelected: (fileObj, name, size) {
                    setState(() {
                      _dlFrontName = '$name ($size)';
                      _dlFrontFile = fileObj;
                    });
                  },
                ),
              ),
              const SizedBox(height: 18),
              ProfileSheetActionButtons(
                secondaryLabel: 'Cancel',
                primaryLabel: 'Done',
                primaryIcon: Icons.check_rounded,
                isLoading: _isSubmitting,
                onSecondaryPressed:
                    _isSubmitting ? null : () => setState(() => _isEditing = false),
                onPrimaryPressed: _save,
              ),
            ]
          : [
              ProfileModalField(label: 'License Number', value: _licenseNumber),
              const SizedBox(height: 12),
              const Text(
                'Uploaded Documents',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.bold,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 8),
              DriverUploadedDocumentRow(
                title: 'Driving License (Front)',
                url: widget.initial.frontDocumentUrl,
                localFile: _dlFrontFile,
              ),
              const SizedBox(height: 24),
              ProfileSheetActionButtons(
                secondaryLabel: 'Close',
                primaryLabel: 'Edit',
                primaryIcon: Icons.edit_outlined,
                onSecondaryPressed: () => Navigator.pop(context),
                onPrimaryPressed: () => setState(() => _isEditing = true),
              ),
            ],
    );
  }
}
