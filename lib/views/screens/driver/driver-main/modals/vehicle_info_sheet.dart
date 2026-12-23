import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../../../../core/constants/app_colors.dart';
import '../../../../../services/driver_service.dart';
import '../widgets/driver_document_widgets.dart';
import '../widgets/driver_profile_sheet_shell.dart';

class VehicleInfoSnapshot {
  const VehicleInfoSnapshot({
    required this.name,
    required this.make,
    required this.model,
    required this.type,
    required this.plate,
    required this.fuelType,
    required this.capacity,
    this.rcDocumentUrl,
    this.pollutionDocumentUrl,
  });

  final String name;
  final String make;
  final String model;
  final String type;
  final String plate;
  final String fuelType;
  final String capacity;
  final String? rcDocumentUrl;
  final String? pollutionDocumentUrl;
}

Future<void> showVehicleInfoSheet({
  required BuildContext context,
  required ImagePicker imagePicker,
  required String driverPhone,
  required VehicleInfoSnapshot initial,
  required void Function(VehicleInfoSnapshot updated, Map<dynamic, dynamic>? serverVehicle) onSaved,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.white,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (_) => _VehicleInfoSheet(
      imagePicker: imagePicker,
      driverPhone: driverPhone,
      initial: initial,
      onSaved: onSaved,
    ),
  );
}

class _VehicleInfoSheet extends StatefulWidget {
  const _VehicleInfoSheet({
    required this.imagePicker,
    required this.driverPhone,
    required this.initial,
    required this.onSaved,
  });

  final ImagePicker imagePicker;
  final String driverPhone;
  final VehicleInfoSnapshot initial;
  final void Function(VehicleInfoSnapshot updated, Map<dynamic, dynamic>? serverVehicle) onSaved;

  @override
  State<_VehicleInfoSheet> createState() => _VehicleInfoSheetState();
}

class _VehicleInfoSheetState extends State<_VehicleInfoSheet> {
  late final TextEditingController _nameCtrl;
  late final TextEditingController _makeCtrl;
  late final TextEditingController _modelCtrl;
  late final TextEditingController _typeCtrl;
  late final TextEditingController _plateCtrl;
  late final TextEditingController _fuelCtrl;

  late VehicleInfoSnapshot _current;
  String? _rcDocName;
  String? _polDocName;
  dynamic _rcDocFile;
  dynamic _polDocFile;
  bool _isEditing = false;
  bool _isSubmitting = false;

  String _cleanCtrl(String v) {
    final lower = v.toLowerCase();
    return (v == '-' || lower.contains('merced') || lower.contains('benz')) ? '' : v;
  }

  @override
  void initState() {
    super.initState();
    _current = widget.initial;
    _nameCtrl = TextEditingController(text: _cleanCtrl(_current.name));
    _makeCtrl = TextEditingController(text: _cleanCtrl(_current.make));
    _modelCtrl = TextEditingController(text: _cleanCtrl(_current.model));
    _typeCtrl = TextEditingController(text: _cleanCtrl(_current.type));
    _plateCtrl = TextEditingController(text: _cleanCtrl(_current.plate));
    _fuelCtrl = TextEditingController(text: _cleanCtrl(_current.fuelType));
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _makeCtrl.dispose();
    _modelCtrl.dispose();
    _typeCtrl.dispose();
    _plateCtrl.dispose();
    _fuelCtrl.dispose();
    super.dispose();
  }

  String _normalizeFuel(String raw) {
    if (raw.isEmpty) return raw;
    final lower = raw.toLowerCase();
    if (lower.contains('petrol')) return 'Petrol';
    if (lower.contains('diesel')) return 'Diesel';
    if (lower.contains('cng')) return 'CNG';
    if (lower.contains('elec') || lower.contains('ev')) return 'Electric';
    if (lower.contains('hyb')) return 'Hybrid';
    return 'Petrol';
  }

  Future<void> _save() async {
    final vName = _nameCtrl.text.trim();
    final vMake = _makeCtrl.text.trim();
    final vModel = _modelCtrl.text.trim();
    final vType = _typeCtrl.text.trim();
    final vPlate = _plateCtrl.text.trim();
    final vFuel = _fuelCtrl.text.trim();

    if (vName.isEmpty && vPlate.isEmpty) {
      showDriverSnackBar(context, 'Please enter vehicle details.');
      return;
    }
    if (vMake.isNotEmpty && RegExp(r'[0-9]').hasMatch(vMake)) {
      showDriverSnackBar(context, 'Make / Brand cannot contain numbers.');
      return;
    }
    if (vType.isNotEmpty && RegExp(r'[0-9]').hasMatch(vType)) {
      showDriverSnackBar(context, 'Vehicle Type cannot contain numbers.');
      return;
    }
    if (vPlate.isNotEmpty && vPlate.length > 10) {
      showDriverSnackBar(context, 'Number Plate must be at most 10 characters.');
      return;
    }

    final normalizedFuel = _normalizeFuel(vFuel);

    setState(() => _isSubmitting = true);
    final res = await DriverService.updateVehicleInfo(
      vehicleName: vName.isNotEmpty ? vName : null,
      vehicleMake: vMake.isNotEmpty ? vMake : null,
      vehicleModel: vModel.isNotEmpty ? vModel : null,
      vehicleType: vType.isNotEmpty ? vType : null,
      vehicleNumberPlate: vPlate.isNotEmpty ? vPlate : null,
      fuelType: normalizedFuel.isNotEmpty ? normalizedFuel : null,
      rcDocumentFile: _rcDocFile,
      pollutionDocumentFile: _polDocFile,
    );
    if (!mounted) return;
    setState(() => _isSubmitting = false);

    if (res['success'] == true) {
      final serverVehicle =
          res['vehicleInformation'] is Map ? res['vehicleInformation'] as Map : null;
      final updated = VehicleInfoSnapshot(
        name: vName.isNotEmpty ? vName : _current.name,
        make: vMake.isNotEmpty ? vMake : _current.make,
        model: vModel.isNotEmpty ? vModel : _current.model,
        type: vType.isNotEmpty ? vType : _current.type,
        plate: vPlate.isNotEmpty ? vPlate : _current.plate,
        fuelType: normalizedFuel.isNotEmpty ? normalizedFuel : _current.fuelType,
        capacity: _current.capacity,
        rcDocumentUrl: _current.rcDocumentUrl,
        pollutionDocumentUrl: _current.pollutionDocumentUrl,
      );
      setState(() {
        _current = updated;
        _isEditing = false;
      });
      widget.onSaved(updated, serverVehicle);

      final cd = widget.driverPhone.replaceAll(RegExp(r'[^0-9]'), '');
      final prefs = await SharedPreferences.getInstance();
      if (vName.isNotEmpty) {
        await prefs.setString('driver_vehicle_$cd', vName);
        await prefs.setString('driver_vehicle_name_$cd', vName);
      }
      if (vMake.isNotEmpty) await prefs.setString('driver_vehicle_make_$cd', vMake);
      if (vModel.isNotEmpty) await prefs.setString('driver_vehicle_model_$cd', vModel);
      if (vType.isNotEmpty) await prefs.setString('driver_vehicle_type_$cd', vType);
      if (vPlate.isNotEmpty) await prefs.setString('driver_vehicle_plate_$cd', vPlate);
      if (normalizedFuel.isNotEmpty) {
        await prefs.setString('driver_vehicle_fuel_$cd', normalizedFuel);
      }

      if (!mounted) return;
      showDriverSnackBar(
        context,
        'Vehicle Information updated successfully! 🎉',
        backgroundColor: AppColors.success,
        duration: const Duration(seconds: 2),
      );
    } else {
      showDriverSnackBar(
        context,
        res['message']?.toString() ?? 'Failed to update vehicle information.',
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final hasRc = _rcDocFile != null ||
        (_current.rcDocumentUrl != null && _current.rcDocumentUrl!.isNotEmpty);
    final hasPol = _polDocFile != null ||
        (_current.pollutionDocumentUrl != null && _current.pollutionDocumentUrl!.isNotEmpty);

    return ProfileSheetShell(
      icon: Icons.directions_car_rounded,
      title: _isEditing ? 'Edit Vehicle Information' : 'Vehicle Information',
      isEditing: _isEditing,
      children: _isEditing
          ? [
              ProfileModalTextField(
                label: 'Vehicle Name',
                controller: _nameCtrl,
                icon: Icons.directions_car_rounded,
                hint: 'e.g. Swift Dzire, Innova, XUV700',
                inputFormatters: [
                  FilteringTextInputFormatter.allow(RegExp(r'[a-zA-Z0-9\s]')),
                ],
              ),
              ProfileModalTextField(
                label: 'Make / Brand',
                controller: _makeCtrl,
                icon: Icons.branding_watermark_rounded,
                hint: 'e.g. Maruti Suzuki, Hyundai, Tata, Kia',
                inputFormatters: [
                  FilteringTextInputFormatter.allow(RegExp(r'[a-zA-Z\s]')),
                ],
              ),
              ProfileModalTextField(
                label: 'Model',
                controller: _modelCtrl,
                icon: Icons.car_repair_rounded,
                hint: 'e.g. VXI, ZXI, 2022',
                inputFormatters: [
                  FilteringTextInputFormatter.allow(RegExp(r'[a-zA-Z0-9\s\-]')),
                ],
              ),
              ProfileModalTextField(
                label: 'Vehicle Type',
                controller: _typeCtrl,
                icon: Icons.category_rounded,
                hint: 'MPV / Sedan / SUV',
                inputFormatters: [
                  FilteringTextInputFormatter.allow(RegExp(r'[a-zA-Z\s]')),
                ],
              ),
              ProfileModalTextField(
                label: 'Number Plate',
                controller: _plateCtrl,
                icon: Icons.badge_outlined,
                hint: 'e.g. AP09BK1234',
                maxLength: 10,
                textCapitalization: TextCapitalization.characters,
                inputFormatters: [
                  FilteringTextInputFormatter.allow(RegExp(r'[a-zA-Z0-9]')),
                  LengthLimitingTextInputFormatter(10),
                  UpperCaseTextFormatter(),
                ],
              ),
              ProfileModalTextField(
                label: 'Fuel Type',
                controller: _fuelCtrl,
                icon: Icons.local_gas_station_rounded,
                hint: 'Diesel / Petrol / CNG / EV',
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
                title: 'Registration Certificate (RC)',
                subtitle: (_current.rcDocumentUrl?.isNotEmpty ?? false)
                    ? 'Document uploaded on server'
                    : 'Upload vehicle RC document or photo (Max: 3 MB)',
                fileName: _rcDocName,
                onView: hasRc
                    ? () => showDriverDocumentPreviewDialog(
                          context,
                          'Registration Certificate (RC)',
                          url: _current.rcDocumentUrl,
                          localFile: _rcDocFile,
                        )
                    : null,
                onPick: () => showDriverDocumentSourcePicker(
                  context: context,
                  imagePicker: widget.imagePicker,
                  title: 'Upload RC Document',
                  onSelected: (fileObj, name, size) {
                    setState(() {
                      _rcDocName = '$name ($size)';
                      _rcDocFile = fileObj;
                    });
                  },
                ),
              ),
              DriverDocumentUploadBox(
                title: 'Pollution Certificate',
                subtitle: (_current.pollutionDocumentUrl?.isNotEmpty ?? false)
                    ? 'Document uploaded on server'
                    : 'Upload valid pollution certificate (Max: 3 MB)',
                fileName: _polDocName,
                onView: hasPol
                    ? () => showDriverDocumentPreviewDialog(
                          context,
                          'Pollution Certificate',
                          url: _current.pollutionDocumentUrl,
                          localFile: _polDocFile,
                        )
                    : null,
                onPick: () => showDriverDocumentSourcePicker(
                  context: context,
                  imagePicker: widget.imagePicker,
                  title: 'Upload Pollution Certificate',
                  onSelected: (fileObj, name, size) {
                    setState(() {
                      _polDocName = '$name ($size)';
                      _polDocFile = fileObj;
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
              ProfileModalField(
                label: 'Vehicle Name',
                value: _cleanCtrl(_current.name).isNotEmpty ? _current.name : '-',
              ),
              ProfileModalField(
                label: 'Make / Brand',
                value: _cleanCtrl(_current.make).isNotEmpty ? _current.make : '-',
              ),
              ProfileModalField(label: 'Model', value: _current.model),
              ProfileModalField(label: 'Type', value: _current.type),
              ProfileModalField(label: 'Number Plate', value: _current.plate),
              ProfileModalField(label: 'Fuel Type', value: _current.fuelType),
              ProfileModalField(
                label: 'Capacity',
                value: _current.capacity.isNotEmpty ? _current.capacity : '-',
              ),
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
                title: 'Registration Certificate (RC)',
                url: _current.rcDocumentUrl,
                localFile: _rcDocFile,
              ),
              DriverUploadedDocumentRow(
                title: 'Pollution Certificate',
                url: _current.pollutionDocumentUrl,
                localFile: _polDocFile,
              ),
              const SizedBox(height: 20),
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
