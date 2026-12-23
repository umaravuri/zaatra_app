import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../services/auth_service.dart';
import '../../../../services/driver_service.dart';
import '../../authorization/login_screen_115.dart';
import 'driver_earnings_history_screen_82.dart';
import 'driver_ratings_reviews_screen_113.dart';
import 'driver_support_help_screen_86.dart';
import 'modals/driving_license_sheet.dart';
import 'modals/personal_info_sheet.dart';
import 'modals/vehicle_info_sheet.dart';
import 'widgets/driver_document_widgets.dart';
import 'widgets/driver_profile_sheet_shell.dart';

class DriverProfileSettingsScreen extends StatefulWidget {
  const DriverProfileSettingsScreen({super.key});

  @override
  State<DriverProfileSettingsScreen> createState() => _DriverProfileSettingsScreenState();
}

class _DriverProfileSettingsScreenState extends State<DriverProfileSettingsScreen> {
  String _driverName = '-';
  String _driverPhone = '-';
  String _driverEmail = '-';
  String _rating = '-';
  String _city = '-';
  String _statusText = '-';
  bool _isVerified = false;

  String _vehicleName = '-';
  String _vehicleMake = '-';
  String _vehicleModel = '-';
  String _vehicleType = '-';
  String _vehiclePlate = '-';
  String _fuelType = '-';
  String _vehicleCapacity = '-';
  String? _rcDocumentUrl;
  String? _pollutionDocumentUrl;

  String _licenseNumber = '-';
  String? _dlFrontDocumentUrl;

  Uint8List? _avatarBytes;
  String? _avatarUrl;
  bool _isUploadingAvatar = false;
  bool _isLoading = true;
  bool _vehicleLoaded = false;
  bool _licenseLoaded = false;

  final ImagePicker _imagePicker = ImagePicker();

  @override
  void initState() {
    super.initState();
    _loadProfileData();
  }

  void _applyVehiclePayload(Map v) {
    final rawName = v['vehicleName']?.toString() ?? '';
    final rawMake = (v['makeBrand'] ?? v['vehicleMake'])?.toString() ?? '';
    if (rawName.isNotEmpty &&
        !rawName.toLowerCase().contains('merced') &&
        !rawName.toLowerCase().contains('benz')) {
      _vehicleName = rawName;
    }
    if (rawMake.isNotEmpty &&
        !rawMake.toLowerCase().contains('merced') &&
        !rawMake.toLowerCase().contains('benz')) {
      _vehicleMake = rawMake;
    }
    final rawModel = v['model'] ?? v['vehicleModel'];
    if (rawModel != null && rawModel.toString().isNotEmpty) {
      _vehicleModel = rawModel.toString();
    }
    final rawType = v['type'] ?? v['vehicleType'];
    if (rawType != null && rawType.toString().isNotEmpty) {
      _vehicleType = rawType.toString();
    }
    final rawPlate = v['numberPlate'] ?? v['vehicleNumberPlate'];
    if (rawPlate != null && rawPlate.toString().isNotEmpty) {
      _vehiclePlate = rawPlate.toString();
    }
    if (v['fuelType'] != null && v['fuelType'].toString().isNotEmpty) {
      _fuelType = v['fuelType'].toString();
    }
    if (v['capacity'] != null && v['capacity'].toString().trim().isNotEmpty) {
      _vehicleCapacity = v['capacity'].toString().trim();
    }

    final docs = v['uploadedDocuments'];
    if (docs is Map) {
      final rc = docs['registrationCertificate'];
      if (rc is Map) {
        final u = (rc['documentUrl'] ?? rc['url'])?.toString().trim();
        if (u != null && u.isNotEmpty) _rcDocumentUrl = u;
      }
      final pol = docs['pollutionCertificate'];
      if (pol is Map) {
        final u = (pol['documentUrl'] ?? pol['url'])?.toString().trim();
        if (u != null && u.isNotEmpty) _pollutionDocumentUrl = u;
      }
    }

    final rcDoc = v['rcDocumentUrl'] ?? v['rcDocument'] ?? v['rcUrl'] ?? v['rc'];
    if (rcDoc != null && rcDoc.toString().trim().isNotEmpty) {
      _rcDocumentUrl = rcDoc.toString().trim();
    }
    final polDoc = v['pollutionDocumentUrl'] ??
        v['pollutionCertificateUrl'] ??
        v['pollutionUrl'] ??
        v['pucUrl'] ??
        v['pollution'];
    if (polDoc != null && polDoc.toString().trim().isNotEmpty) {
      _pollutionDocumentUrl = polDoc.toString().trim();
    }
  }

  void _applyLicensePayload(Map l) {
    if (l['licenseNumber'] != null && l['licenseNumber'].toString().isNotEmpty) {
      _licenseNumber = l['licenseNumber'].toString();
    }
    final frontObj = l['front'];
    if (frontObj is Map) {
      final u = (frontObj['documentUrl'] ?? frontObj['url'])?.toString().trim();
      if (u != null && u.isNotEmpty) _dlFrontDocumentUrl = u;
    }
    final dlFront = l['drivingLicenseFrontUrl'] ??
        l['licenseFrontUrl'] ??
        l['drivingLicense'] ??
        l['licenseFront'] ??
        l['frontUrl'];
    if (dlFront != null && dlFront.toString().trim().isNotEmpty) {
      _dlFrontDocumentUrl = dlFront.toString().trim();
    }
  }

  bool _matchesCurrentPhone(dynamic phoneVal, String cleanDigits) {
    if (phoneVal == null || cleanDigits.isEmpty) return false;
    final digits = phoneVal.toString().replaceAll(RegExp(r'[^0-9]'), '');
    if (digits.isEmpty) return false;
    return digits == cleanDigits ||
        (digits.length >= 10 && cleanDigits.length >= 10 && digits.endsWith(cleanDigits));
  }

  Future<void> _loadProfileData() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final currentPhone = prefs.getString('currentPhone') ?? '';
      final cleanDigits = currentPhone.replaceAll(RegExp(r'[^0-9]'), '');

      if (currentPhone.isNotEmpty) _driverPhone = currentPhone;
      final savedName = prefs.getString('user_name_$cleanDigits') ??
          prefs.getString('currentUserName') ??
          '';
      if (savedName.isNotEmpty) _driverName = savedName;

      final savedAvatar = prefs.getString('driver_avatar_base64_$cleanDigits');
      if (savedAvatar != null && savedAvatar.isNotEmpty) {
        try {
          _avatarBytes = base64Decode(savedAvatar);
        } catch (_) {}
      }
      final savedPhotoUrl = prefs.getString('driver_photo_url_$cleanDigits');
      if (savedPhotoUrl != null && savedPhotoUrl.isNotEmpty) {
        _avatarUrl = savedPhotoUrl;
      }

      _vehicleName = prefs.getString('driver_vehicle_$cleanDigits') ??
          prefs.getString('driver_vehicle_name_$cleanDigits') ??
          '-';
      _vehicleMake = prefs.getString('driver_vehicle_make_$cleanDigits') ?? '-';
      _vehicleModel = prefs.getString('driver_vehicle_model_$cleanDigits') ?? '-';
      _vehicleType = prefs.getString('driver_vehicle_type_$cleanDigits') ?? '-';
      _vehiclePlate = prefs.getString('driver_vehicle_plate_$cleanDigits') ?? '-';
      _fuelType = prefs.getString('driver_vehicle_fuel_$cleanDigits') ?? '-';
      _licenseNumber = prefs.getString('driver_license_$cleanDigits') ?? '-';
      _city = prefs.getString('driver_city_$cleanDigits') ?? '-';

      // 1. Fetch Full Driver Profile (GET /api/drivers/profile)
      bool loadedFullProfile = false;
      try {
        final fullRes = await DriverService.getDriverProfile(phone: currentPhone);
        if (fullRes['success'] == true && fullRes['profile'] is Map) {
          final profile = fullRes['profile'] as Map;
          final header = profile['header'];
          final personal = profile['personalInformation'];
          final vehicle = profile['vehicleInformation'];
          final license = profile['drivingLicense'];

          final hPhone = header is Map ? (header['phone'] ?? header['phoneNumber']) : null;
          final pPhone =
              personal is Map ? (personal['phoneNumber'] ?? personal['phone']) : null;
          final checkPhone = hPhone ?? pPhone;
          final matches = cleanDigits.isEmpty ||
              checkPhone == null ||
              _matchesCurrentPhone(checkPhone, cleanDigits);

          if (matches) {
            loadedFullProfile = true;
            if (header is Map) {
              if (header['name'] != null && header['name'].toString().isNotEmpty) {
                _driverName = header['name'].toString();
              }
              if (header['phone'] != null && header['phone'].toString().isNotEmpty) {
                _driverPhone = header['phone'].toString();
              }
              if (header['email'] != null && header['email'].toString().isNotEmpty) {
                _driverEmail = header['email'].toString();
              }
              if (header['status'] != null && header['status'].toString().isNotEmpty) {
                _statusText = header['status'].toString();
              }
              if (header['isVerified'] is bool) {
                _isVerified = header['isVerified'] as bool;
              } else if (header['isApproved'] is bool) {
                _isVerified = header['isApproved'] as bool;
              }
              if (header['rating'] is num) {
                _rating = (header['rating'] as num).toStringAsFixed(1);
              }
              final hPhoto = header['avatarUrl'] ??
                  header['driverPhotoUrl'] ??
                  header['photoUrl'] ??
                  header['avatar'] ??
                  header['driverPhoto'] ??
                  header['photo'];
              if (hPhoto != null && hPhoto.toString().trim().isNotEmpty) {
                _avatarUrl = hPhoto.toString().trim();
              }
            }

            if (personal is Map) {
              if (personal['fullName'] != null &&
                  personal['fullName'].toString().isNotEmpty) {
                _driverName = personal['fullName'].toString();
              }
              if (personal['phoneNumber'] != null &&
                  personal['phoneNumber'].toString().isNotEmpty) {
                _driverPhone = personal['phoneNumber'].toString();
              }
              if (personal['email'] != null && personal['email'].toString().isNotEmpty) {
                _driverEmail = personal['email'].toString();
              }
              if (personal['city'] != null && personal['city'].toString().isNotEmpty) {
                _city = personal['city'].toString();
              }
              if (personal['status'] != null &&
                  personal['status'].toString().isNotEmpty) {
                _statusText = personal['status'].toString();
              }
            }

            if (vehicle is Map) _applyVehiclePayload(vehicle);
            if (license is Map) _applyLicensePayload(license);
          }
        }
      } catch (_) {}

      // 2. Fallback to Personal Info endpoint if full profile wasn't loaded
      if (!loadedFullProfile) {
        try {
          final personalRes = await DriverService.getPersonalInfo(phone: currentPhone);
          if (personalRes['success'] == true) {
            final p = personalRes['personalInformation'] ??
                personalRes['data'] ??
                personalRes;
            if (p is Map) {
              final pPhone = p['phoneNumber'] ?? p['phone'] ?? p['mobileNumber'];
              final pMatches = cleanDigits.isEmpty ||
                  (pPhone != null && _matchesCurrentPhone(pPhone, cleanDigits));
              final isMadhavSeed =
                  (p['fullName']?.toString().toLowerCase() == 'madhav' ||
                          p['name']?.toString().toLowerCase() == 'madhav') &&
                      cleanDigits != '7417417417';

              if (pMatches && !isMadhavSeed) {
                if (p['fullName'] != null && p['fullName'].toString().isNotEmpty) {
                  _driverName = p['fullName'].toString();
                }
                if (p['phoneNumber'] != null &&
                    p['phoneNumber'].toString().isNotEmpty) {
                  _driverPhone = p['phoneNumber'].toString();
                }
                if (p['email'] != null && p['email'].toString().isNotEmpty) {
                  _driverEmail = p['email'].toString();
                }
                if (p['city'] != null && p['city'].toString().isNotEmpty) {
                  _city = p['city'].toString();
                }
                if (p['status'] != null) _statusText = p['status'].toString();

                final verifiedFlag =
                    p['isVerifiedByAdmin'] ?? p['isVerified'] ?? p['verified'];
                if (verifiedFlag is bool) {
                  _isVerified = verifiedFlag;
                } else if (_statusText.toLowerCase().contains('verified') &&
                    !_statusText.toLowerCase().contains('unverified')) {
                  _isVerified = true;
                }

                final pPhoto = p['avatarUrl'] ??
                    p['driverPhotoUrl'] ??
                    p['driverPhoto'] ??
                    p['avatar'] ??
                    p['photo'];
                if (pPhoto != null && pPhoto.toString().trim().isNotEmpty) {
                  _avatarUrl = pPhoto.toString().trim();
                } else {
                  _avatarBytes = null;
                  _avatarUrl = null;
                  await prefs.remove('driver_avatar_base64_$cleanDigits');
                  await prefs.remove('driver_photo_url_$cleanDigits');
                }
              }
            }
          }
        } catch (_) {}
      }

      // 3. Fetch driver approval status if available
      try {
        final status = await DriverService.getDriverApprovalStatus(phone: currentPhone);
        if (status['success'] == true && status['driver'] is Map) {
          final d = status['driver'] as Map;
          final dPhone = d['phone'] ?? d['phoneNumber'];
          final dMatches = cleanDigits.isEmpty ||
              (dPhone != null && _matchesCurrentPhone(dPhone, cleanDigits));
          final isMadhavSeed = (d['name']?.toString().toLowerCase() == 'madhav') &&
              cleanDigits != '7417417417';

          if (dMatches && !isMadhavSeed) {
            if (d['name'] != null && d['name'].toString().isNotEmpty) {
              _driverName = d['name'].toString();
            }
            if (d['vehicle'] != null) {
              final rawVeh = d['vehicle'].toString();
              if (!rawVeh.toLowerCase().contains('merced') &&
                  !rawVeh.toLowerCase().contains('benz')) {
                _vehicleName = rawVeh;
              }
            }
            if (d['vehicleMake'] != null) {
              final rawMake = d['vehicleMake'].toString();
              if (!rawMake.toLowerCase().contains('merced') &&
                  !rawMake.toLowerCase().contains('benz')) {
                _vehicleMake = rawMake;
              }
            }
            if (d['vehicleModel'] != null) _vehicleModel = d['vehicleModel'].toString();
            if (d['vehicleType'] != null) _vehicleType = d['vehicleType'].toString();
            if (d['vehicleNumberPlate'] != null) {
              _vehiclePlate = d['vehicleNumberPlate'].toString();
            }
            if (d['fuelType'] != null || d['vehicleFuelType'] != null) {
              _fuelType = (d['fuelType'] ?? d['vehicleFuelType']).toString();
            }
          }
        }
      } catch (_) {}

      if (_driverName == '-' || _driverName.trim().isEmpty) _driverName = 'Driver';
      if (_rating == '-' || _rating.trim().isEmpty) _rating = 'New';

      if (mounted) setState(() => _isLoading = false);
    } catch (_) {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _ensureVehicleLoaded() async {
    if (_vehicleLoaded) return;
    _vehicleLoaded = true;
    try {
      final vehRes = await DriverService.getVehicleInfo(phone: _driverPhone);
      if (vehRes['success'] == true) {
        final v = vehRes['vehicleInformation'] ?? vehRes['data'] ?? vehRes;
        if (v is Map && mounted) {
          setState(() => _applyVehiclePayload(v));
        }
      }
    } catch (_) {}
  }

  Future<void> _ensureLicenseLoaded() async {
    if (_licenseLoaded) return;
    _licenseLoaded = true;
    try {
      final licRes = await DriverService.getDrivingLicenseInfo(phone: _driverPhone);
      if (licRes['success'] == true) {
        final l = licRes['drivingLicense'] ??
            licRes['licenseInformation'] ??
            licRes['data'] ??
            licRes;
        if (l is Map && mounted) {
          setState(() => _applyLicensePayload(l));
        }
      }
    } catch (_) {}
  }

  void _openPersonalInfoModal() {
    showPersonalInfoSheet(
      context: context,
      initial: PersonalInfoSnapshot(
        name: _driverName,
        phone: _driverPhone,
        email: _driverEmail,
        city: _city,
        statusText: _statusText,
      ),
      onSaved: (updated) {
        if (!mounted) return;
        setState(() {
          _driverName = updated.name;
          _driverPhone = updated.phone;
          _driverEmail = updated.email;
          _city = updated.city;
        });
      },
    );
  }

  Future<void> _openVehicleInfoModal() async {
    await _ensureVehicleLoaded();
    if (!mounted) return;
    await showVehicleInfoSheet(
      context: context,
      imagePicker: _imagePicker,
      driverPhone: _driverPhone,
      initial: VehicleInfoSnapshot(
        name: _vehicleName,
        make: _vehicleMake,
        model: _vehicleModel,
        type: _vehicleType,
        plate: _vehiclePlate,
        fuelType: _fuelType,
        capacity: _vehicleCapacity,
        rcDocumentUrl: _rcDocumentUrl,
        pollutionDocumentUrl: _pollutionDocumentUrl,
      ),
      onSaved: (updated, serverVehicle) {
        if (!mounted) return;
        setState(() {
          _vehicleName = updated.name;
          _vehicleMake = updated.make;
          _vehicleModel = updated.model;
          _vehicleType = updated.type;
          _vehiclePlate = updated.plate;
          _fuelType = updated.fuelType;
          if (serverVehicle != null) _applyVehiclePayload(serverVehicle);
        });
      },
    );
  }

  Future<void> _openDrivingLicenseModal() async {
    await _ensureLicenseLoaded();
    if (!mounted) return;
    await showDrivingLicenseSheet(
      context: context,
      imagePicker: _imagePicker,
      driverPhone: _driverPhone,
      initial: DrivingLicenseSnapshot(
        licenseNumber: _licenseNumber,
        frontDocumentUrl: _dlFrontDocumentUrl,
      ),
      onSaved: (licenseNumber, serverLicense) {
        if (!mounted) return;
        setState(() {
          _licenseNumber = licenseNumber;
          if (serverLicense != null) _applyLicensePayload(serverLicense);
        });
      },
    );
  }

  Future<void> _pickAndUploadAvatar() async {
    try {
      final XFile? file = await _imagePicker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 85,
      );
      if (file == null) return;

      final ext = file.name.split('.').last.toLowerCase();
      if (ext != 'png' && ext != 'jpg' && ext != 'jpeg') {
        if (mounted) showDriverSnackBar(context, 'Please select a PNG or JPEG image.');
        return;
      }

      final bytes = await file.readAsBytes();
      if (bytes.lengthInBytes > 5 * 1024 * 1024) {
        if (mounted) showDriverSnackBar(context, 'Image size must be under 5MB.');
        return;
      }

      setState(() {
        _avatarBytes = bytes;
        _isUploadingAvatar = true;
      });

      final prefs = await SharedPreferences.getInstance();
      final currentPhone = prefs.getString('currentPhone') ?? '';
      final cleanDigits = currentPhone.replaceAll(RegExp(r'[^0-9]'), '');
      if (cleanDigits.isNotEmpty) {
        await prefs.setString('driver_avatar_base64_$cleanDigits', base64Encode(bytes));
      }

      final uploadRes = await DriverService.uploadProfilePhoto(file);
      if (!mounted) return;
      setState(() => _isUploadingAvatar = false);

      if (uploadRes['success'] == true) {
        final headerPhoto =
            uploadRes['profile'] is Map && uploadRes['profile']['header'] is Map
                ? uploadRes['profile']['header']['avatarUrl']?.toString()
                : null;
        final uploadedUrl = uploadRes['resolvedPhotoUrl']?.toString() ??
            uploadRes['avatarUrl']?.toString() ??
            uploadRes['driverPhotoUrl']?.toString() ??
            uploadRes['photoUrl']?.toString() ??
            headerPhoto ??
            uploadRes['avatar']?.toString() ??
            uploadRes['driverPhoto']?.toString();
        if (uploadedUrl != null && uploadedUrl.isNotEmpty) {
          setState(() => _avatarUrl = uploadedUrl);
        }
        showDriverSnackBar(
          context,
          uploadRes['message']?.toString() ?? 'Profile photo updated successfully! 🎉',
          backgroundColor: AppColors.success,
          duration: const Duration(seconds: 2),
        );
      } else {
        showDriverSnackBar(
          context,
          uploadRes['message']?.toString() ?? 'Failed to sync photo with server.',
        );
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isUploadingAvatar = false);
        showDriverSnackBar(context, 'Failed to pick image: $e');
      }
    }
  }

  Future<void> _confirmLogout() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('Confirm Logout'),
        content: const Text('Are you sure you want to log out of your driver account?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel', style: TextStyle(color: AppColors.textSecondary)),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: ElevatedButton.styleFrom(backgroundColor: Colors.redAccent),
            child: const Text('Logout', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
    if (confirm != true) return;

    await AuthService.logout();
    if (!mounted) return;
    showDriverSnackBar(
      context,
      'Logged Out Successfully.',
      backgroundColor: AppColors.primary,
    );
    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(builder: (_) => const LoginScreen(isExistingUser: true)),
      (route) => false,
    );
  }

  Future<void> _showDeleteAccountDialog() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Row(
          children: [
            Icon(Icons.warning_amber_rounded, color: Colors.redAccent, size: 24),
            SizedBox(width: 8),
            Text('Delete Account', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
          ],
        ),
        content: const Text(
          'Are you sure you want to permanently delete your Zaatra account?\n\n'
          'This will remove all your profile information, ride history, documents, and credentials. '
          'This action cannot be undone.',
          style: TextStyle(fontSize: 14, color: AppColors.textSecondary, height: 1.4),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel', style: TextStyle(color: AppColors.textSecondary)),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: ElevatedButton.styleFrom(backgroundColor: Colors.redAccent),
            child: const Text(
              'Delete Forever',
              style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
            ),
          ),
        ],
      ),
    );
    if (confirm != true || !mounted) return;

    final res = await AuthService.deleteAccount();
    if (!mounted) return;
    showDriverSnackBar(
      context,
      res['success'] == true
          ? 'Your Zaatra account has been deleted.'
          : 'Account deleted locally.',
    );
    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(builder: (_) => const LoginScreen(isExistingUser: false)),
      (route) => false,
    );
  }

  String _getInitials(String name) {
    if (name.trim().isEmpty) return 'Za';
    final parts = name.trim().split(RegExp(r'\s+'));
    if (parts.length >= 2) return '${parts[0][0]}${parts[1][0]}'.toUpperCase();
    return name.substring(0, name.length >= 2 ? 2 : 1).toUpperCase();
  }

  Widget _buildInitials(String initials) => Center(
        child: Text(
          initials,
          style: const TextStyle(
            fontSize: 22,
            fontWeight: FontWeight.bold,
            color: AppColors.primary,
          ),
        ),
      );

  Widget _buildSettingsItem({
    required IconData icon,
    required String title,
    bool isLogout = false,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Row(
          children: [
            Icon(
              icon,
              color: isLogout ? Colors.redAccent : AppColors.textPrimary,
              size: 22,
            ),
            const SizedBox(width: 18),
            Expanded(
              child: Text(
                title,
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.bold,
                  color: isLogout ? Colors.redAccent : AppColors.textPrimary,
                ),
              ),
            ),
            if (!isLogout)
              const Icon(Icons.chevron_right_rounded, color: AppColors.textMuted, size: 22),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final initials = _getInitials(_driverName);
    final resolvedAvatarUrl = resolveDriverAssetUrl(_avatarUrl);

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        leading: IconButton(
          tooltip: 'Back',
          icon: const Icon(Icons.arrow_back_ios_new_rounded, color: Colors.white, size: 20),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text(
          'Driver Profile',
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
        ),
        centerTitle: true,
        backgroundColor: AppColors.primary,
        elevation: 0,
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator(color: AppColors.primary))
          : Stack(
              fit: StackFit.expand,
              children: [
                Positioned(
                  left: 0,
                  right: 0,
                  bottom: 0,
                  child: IgnorePointer(
                    child: Image.asset(
                      'assets/images/image 31.png',
                      fit: BoxFit.fitWidth,
                      alignment: Alignment.bottomCenter,
                      errorBuilder: (_, __, ___) => const SizedBox.shrink(),
                    ),
                  ),
                ),
                SingleChildScrollView(
                  child: Column(
                    children: [
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.fromLTRB(20, 20, 20, 40),
                        decoration: const BoxDecoration(color: AppColors.primary),
                        child: Row(
                          children: [
                            GestureDetector(
                              onTap: _pickAndUploadAvatar,
                              child: Stack(
                                children: [
                                  Container(
                                    width: 64,
                                    height: 64,
                                    decoration: BoxDecoration(
                                      color: Colors.white,
                                      shape: BoxShape.circle,
                                      border: Border.all(
                                        color: Colors.white.withAlpha(200),
                                        width: 2,
                                      ),
                                    ),
                                    child: ClipOval(
                                      child: _isUploadingAvatar
                                          ? const Center(
                                              child: SizedBox(
                                                width: 24,
                                                height: 24,
                                                child: CircularProgressIndicator(
                                                  strokeWidth: 2.5,
                                                  color: AppColors.primary,
                                                ),
                                              ),
                                            )
                                          : _avatarBytes != null
                                              ? Image.memory(
                                                  _avatarBytes!,
                                                  width: 64,
                                                  height: 64,
                                                  fit: BoxFit.cover,
                                                )
                                              : resolvedAvatarUrl != null
                                                  ? Image.network(
                                                      resolvedAvatarUrl,
                                                      width: 64,
                                                      height: 64,
                                                      fit: BoxFit.cover,
                                                      errorBuilder: (_, __, ___) =>
                                                          _buildInitials(initials),
                                                    )
                                                  : _buildInitials(initials),
                                    ),
                                  ),
                                  Positioned(
                                    bottom: 0,
                                    right: 0,
                                    child: Container(
                                      padding: const EdgeInsets.all(5),
                                      decoration: const BoxDecoration(
                                        color: Colors.white,
                                        shape: BoxShape.circle,
                                        boxShadow: [
                                          BoxShadow(
                                            color: Colors.black26,
                                            blurRadius: 4,
                                            offset: Offset(0, 2),
                                          ),
                                        ],
                                      ),
                                      child: const Icon(
                                        Icons.camera_alt_rounded,
                                        color: AppColors.primary,
                                        size: 14,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 16),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    _driverName,
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 20,
                                      fontWeight: FontWeight.bold,
                                    ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    _driverPhone,
                                    style: const TextStyle(
                                      color: Colors.white70,
                                      fontSize: 13,
                                    ),
                                  ),
                                  const SizedBox(height: 6),
                                  GestureDetector(
                                    onTap: () => Navigator.push(
                                      context,
                                      MaterialPageRoute(
                                        builder: (_) => const DriverRatingsReviewsScreen(),
                                      ),
                                    ),
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        const Icon(
                                          Icons.star_rounded,
                                          color: Color(0xFFFFB300),
                                          size: 18,
                                        ),
                                        const SizedBox(width: 4),
                                        Text(
                                          _rating,
                                          style: const TextStyle(
                                            color: Colors.white,
                                            fontSize: 14,
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                        const SizedBox(width: 8),
                                        Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 8,
                                            vertical: 2,
                                          ),
                                          decoration: BoxDecoration(
                                            color: Colors.white.withAlpha(40),
                                            borderRadius: BorderRadius.circular(10),
                                          ),
                                          child: Text(
                                            _isVerified ? 'Verified' : 'Unverified',
                                            style: const TextStyle(
                                              color: Colors.white,
                                              fontSize: 11,
                                              fontWeight: FontWeight.w600,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                      Container(
                        transform: Matrix4.translationValues(0, -20, 0),
                        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
                        decoration: const BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
                        ),
                        child: Column(
                          children: [
                            _buildSettingsItem(
                              icon: Icons.person_outline_rounded,
                              title: 'Personal Information',
                              onTap: _openPersonalInfoModal,
                            ),
                            const Divider(height: 24, color: AppColors.border),
                            _buildSettingsItem(
                              icon: Icons.directions_car_outlined,
                              title: 'Vehicle Information',
                              onTap: _openVehicleInfoModal,
                            ),
                            const Divider(height: 24, color: AppColors.border),
                            _buildSettingsItem(
                              icon: Icons.description_outlined,
                              title: 'Driving License',
                              onTap: _openDrivingLicenseModal,
                            ),
                            const Divider(height: 24, color: AppColors.border),
                            _buildSettingsItem(
                              icon: Icons.support_agent_rounded,
                              title: 'Help & Support',
                              onTap: () => Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => const DriverSupportHelpScreen(),
                                ),
                              ),
                            ),
                            const Divider(height: 24, color: AppColors.border),
                            _buildSettingsItem(
                              icon: Icons.local_gas_station_rounded,
                              title: 'Fuel Share',
                              onTap: () => Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => const DriverEarningsHistoryScreen(),
                                ),
                              ),
                            ),
                            const Divider(height: 24, color: AppColors.border),
                            _buildSettingsItem(
                              icon: Icons.logout_rounded,
                              title: 'Logout',
                              isLogout: true,
                              onTap: _confirmLogout,
                            ),
                            const Divider(height: 24, color: AppColors.border),
                            _buildSettingsItem(
                              icon: Icons.delete_forever_rounded,
                              title: 'Delete Account from Zaatra',
                              isLogout: true,
                              onTap: _showDeleteAccountDialog,
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 40),
                      const Text(
                        'App Version 2.5.0',
                        style: TextStyle(
                          fontSize: 13,
                          color: AppColors.textMuted,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      const SizedBox(height: 30),
                    ],
                  ),
                ),
              ],
            ),
    );
  }
}
