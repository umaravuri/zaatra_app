import 'package:flutter/material.dart';
import '../../../../../core/constants/app_colors.dart';
import '../widgets/driver_profile_sheet_shell.dart';

Future<void> showNotificationSettingsSheet({required BuildContext context}) =>
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => const DriverNotificationSettingsSheet(),
    );

class DriverNotificationSettingsSheet extends StatefulWidget {
  const DriverNotificationSettingsSheet({super.key});

  /// Keep locked ON until a backend driver notification preference endpoint exists.
  static const bool notificationsLockedOn = true;
  static const String mandatoryNotice =
      'Notifications are required for drivers and cannot be turned off.';
  static const List<String> _includedAlerts = [
    'Ride requests & booking updates',
    'Passenger messages',
    'Trip start, pickup & completion alerts',
    'Important account & safety updates',
  ];

  @override
  State<DriverNotificationSettingsSheet> createState() =>
      _DriverNotificationSettingsSheetState();
}

class _DriverNotificationSettingsSheetState
    extends State<DriverNotificationSettingsSheet> {
  bool _showNotice = false;

  @override
  Widget build(BuildContext context) {
    return ProfileSheetShell(
      icon: Icons.notifications_active_outlined,
      title: 'Notification Settings',
      isEditing: false,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(
            color: const Color(0xFFF9F8FD),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: AppColors.border),
          ),
          child: Row(
            children: [
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text('All Driver Notifications',
                            style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: AppColors.textPrimary)),
                        SizedBox(width: 6),
                        Icon(Icons.lock_outline_rounded, size: 16, color: AppColors.primary),
                      ],
                    ),
                    SizedBox(height: 2),
                    Text('Always enabled for drivers',
                        style: TextStyle(fontSize: 12, color: AppColors.textSecondary)),
                  ],
                ),
              ),
              Switch(
                value: true,
                activeThumbColor: Colors.white,
                activeTrackColor: AppColors.primary,
                onChanged: (_) => setState(() => _showNotice = true),
              ),
            ],
          ),
        ),
        if (_showNotice)
          const Padding(
            padding: EdgeInsets.only(top: 10),
            child: Row(
              children: [
                Icon(Icons.info_outline_rounded, size: 16, color: AppColors.primary),
                SizedBox(width: 8),
                Expanded(
                  child: Text(DriverNotificationSettingsSheet.mandatoryNotice,
                      style: TextStyle(fontSize: 12.5, color: AppColors.textPrimary)),
                ),
              ],
            ),
          ),
        const SizedBox(height: 16),
        const Text('Included Alerts',
            style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.bold, color: AppColors.textPrimary)),
        const SizedBox(height: 8),
        for (final label in DriverNotificationSettingsSheet._includedAlerts)
          Padding(
            padding: const EdgeInsets.only(bottom: 6),
            child: Row(
              children: [
                const Icon(Icons.check_circle_rounded, size: 16, color: AppColors.primary),
                const SizedBox(width: 8),
                Expanded(child: Text(label, style: const TextStyle(fontSize: 13, color: AppColors.textSecondary))),
              ],
            ),
          ),
        const SizedBox(height: 16),
        SizedBox(
          width: double.infinity,
          height: 46,
          child: OutlinedButton(
            onPressed: () => Navigator.pop(context),
            style: OutlinedButton.styleFrom(
              side: const BorderSide(color: AppColors.primary),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
            child: const Text('Close', style: TextStyle(color: AppColors.primary, fontWeight: FontWeight.bold)),
          ),
        ),
      ],
    );
  }
}
