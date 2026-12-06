import 'package:flutter/material.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../services/stay_api_service.dart';
import '../../../widgets/customer_booking_widgets.dart';
import 'stay_booking_summary_screen.dart';

class StayGuestDetailsScreen extends StatefulWidget {
  final String propertyId;
  final String propertyTitle;
  final String propertyAddress;
  final String checkInIso;
  final String checkOutIso;
  final int roomsCount;
  final int adultsCount;
  final int childrenCount;
  final bool hasPets;
  final List<Map<String, dynamic>> selectedUnits;
  final String roomTitle;
  final double pricePerNight;
  final String ratePlan;

  const StayGuestDetailsScreen({
    super.key,
    required this.propertyId,
    required this.propertyTitle,
    this.propertyAddress = '',
    required this.checkInIso,
    required this.checkOutIso,
    required this.roomsCount,
    required this.adultsCount,
    required this.childrenCount,
    required this.hasPets,
    required this.selectedUnits,
    required this.roomTitle,
    required this.pricePerNight,
    required this.ratePlan,
  });

  @override
  State<StayGuestDetailsScreen> createState() => _StayGuestDetailsScreenState();
}

class _StayGuestDetailsScreenState extends State<StayGuestDetailsScreen> {
  final _formKey = GlobalKey<FormState>();
  final _fullNameCtrl = TextEditingController();
  final _lastNameCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();
  final _cityCtrl = TextEditingController();
  final _countryCtrl = TextEditingController(text: 'India');
  final _pincodeCtrl = TextEditingController();

  String _checkInTime = '12:00 PM - 2:00 PM';
  String _purpose = 'leisure';
  bool _saveForFutureBooking = true;
  bool _isLoadingSaved = true;

  @override
  void initState() {
    super.initState();
    _loadSavedDetails();
  }

  Future<void> _loadSavedDetails() async {
    final saved = await StayApiService.getSavedGuestDetails();
    if (!mounted) return;
    if (saved != null) {
      _fullNameCtrl.text = saved.fullName;
      _lastNameCtrl.text = saved.lastName;
      _emailCtrl.text = saved.email;
      _phoneCtrl.text = saved.phone;
      _pincodeCtrl.text = saved.pincode;
      _cityCtrl.text = saved.city;
      if (saved.country.isNotEmpty) _countryCtrl.text = saved.country;
    }
    setState(() => _isLoadingSaved = false);
  }

  @override
  void dispose() {
    _fullNameCtrl.dispose();
    _lastNameCtrl.dispose();
    _emailCtrl.dispose();
    _phoneCtrl.dispose();
    _cityCtrl.dispose();
    _countryCtrl.dispose();
    _pincodeCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: CustomerAppBar(
        title: 'Guest Details',
        subtitle: '${widget.propertyTitle} • ${widget.roomTitle}',
      ),
      body: _isLoadingSaved
          ? const Center(child: CircularProgressIndicator())
          : Column(
              children: [
                Expanded(
                  child: Form(
                    key: _formKey,
                    child: ListView(
                      padding: const EdgeInsets.all(16),
                      children: [
                        _buildSectionCard(
                          title: 'Primary Guest Information',
                          children: [
                            _buildField(_fullNameCtrl, 'First / Full Name', Icons.person_outline),
                            const SizedBox(height: 12),
                            _buildField(_lastNameCtrl, 'Last Name', Icons.person_outline),
                            const SizedBox(height: 12),
                            _buildField(_emailCtrl, 'Email Address', Icons.email_outlined,
                                keyboardType: TextInputType.emailAddress),
                            const SizedBox(height: 12),
                            _buildField(_phoneCtrl, 'Phone Number', Icons.phone_outlined,
                                keyboardType: TextInputType.phone),
                            const SizedBox(height: 12),
                            Row(
                              children: [
                                Expanded(child: _buildField(_cityCtrl, 'City', Icons.location_city_outlined)),
                                const SizedBox(width: 12),
                                Expanded(child: _buildField(_countryCtrl, 'Country', Icons.public_outlined)),
                              ],
                            ),
                            const SizedBox(height: 12),
                            _buildField(_pincodeCtrl, 'Pincode', Icons.pin_drop_outlined,
                                keyboardType: TextInputType.number),
                          ],
                        ),
                        const SizedBox(height: 16),
                        _buildSectionCard(
                          title: 'Trip Purpose',
                          children: [
                            Wrap(
                              spacing: 8,
                              children: ['leisure', 'business', 'events'].map((p) {
                                final selected = _purpose == p;
                                return ChoiceChip(
                                  label: Text(p[0].toUpperCase() + p.substring(1)),
                                  selected: selected,
                                  selectedColor: AppColors.primaryBackground,
                                  labelStyle: TextStyle(
                                    color: selected ? AppColors.primary : AppColors.textPrimary,
                                    fontWeight: selected ? FontWeight.bold : FontWeight.normal,
                                  ),
                                  onSelected: (_) => setState(() => _purpose = p),
                                );
                              }).toList(),
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),
                        _buildSectionCard(
                          title: 'Expected Check-in Time',
                          children: [
                            Wrap(
                              spacing: 8,
                              runSpacing: 8,
                              children: [
                                '11:00 AM - 12:00 PM',
                                '12:00 PM - 2:00 PM',
                                '2:00 PM - 4:00 PM',
                                'After 4:00 PM',
                              ].map((slot) {
                                final selected = _checkInTime == slot;
                                return ChoiceChip(
                                  label: Text(slot, style: const TextStyle(fontSize: 12)),
                                  selected: selected,
                                  selectedColor: AppColors.primaryBackground,
                                  labelStyle: TextStyle(
                                    color: selected ? AppColors.primary : AppColors.textPrimary,
                                    fontWeight: selected ? FontWeight.bold : FontWeight.normal,
                                  ),
                                  onSelected: (_) => setState(() => _checkInTime = slot),
                                );
                              }).toList(),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        CheckboxListTile(
                          value: _saveForFutureBooking,
                          onChanged: (v) => setState(() => _saveForFutureBooking = v ?? true),
                          title: const Text('Save details for future bookings', style: TextStyle(fontSize: 13.5)),
                          controlAffinity: ListTileControlAffinity.leading,
                          contentPadding: EdgeInsets.zero,
                        ),
                      ],
                    ),
                  ),
                ),
                Container(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
                  decoration: const BoxDecoration(
                    color: Colors.white,
                    border: Border(top: BorderSide(color: AppColors.border)),
                  ),
                  child: SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: () {
                        if (!_formKey.currentState!.validate()) return;
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => StayBookingSummaryScreen(
                              propertyId: widget.propertyId,
                              propertyTitle: widget.propertyTitle,
                              propertyAddress: widget.propertyAddress,
                              checkInIso: widget.checkInIso,
                              checkOutIso: widget.checkOutIso,
                              roomsCount: widget.roomsCount,
                              adultsCount: widget.adultsCount,
                              childrenCount: widget.childrenCount,
                              hasPets: widget.hasPets,
                              selectedUnits: widget.selectedUnits,
                              roomTitle: widget.roomTitle,
                              ratePlan: widget.ratePlan,
                              fullName: _fullNameCtrl.text.trim(),
                              lastName: _lastNameCtrl.text.trim(),
                              email: _emailCtrl.text.trim(),
                              phone: _phoneCtrl.text.trim(),
                              pincode: _pincodeCtrl.text.trim(),
                              city: _cityCtrl.text.trim(),
                              country: _countryCtrl.text.trim(),
                              purpose: _purpose,
                              saveForFutureBooking: _saveForFutureBooking,
                              checkInTime: _checkInTime,
                            ),
                          ),
                        );
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primary,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                      child: const Text('Review Booking Summary', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
                    ),
                  ),
                ),
              ],
            ),
    );
  }

  Widget _buildSectionCard({required String title, required List<Widget> children}) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: AppColors.textPrimary)),
          const SizedBox(height: 12),
          ...children,
        ],
      ),
    );
  }

  Widget _buildField(
    TextEditingController ctrl,
    String label,
    IconData icon, {
    TextInputType keyboardType = TextInputType.text,
  }) {
    return TextFormField(
      controller: ctrl,
      keyboardType: keyboardType,
      validator: (v) => (v == null || v.trim().isEmpty) ? 'Required' : null,
      decoration: InputDecoration(
        labelText: label,
        prefixIcon: Icon(icon, size: 20, color: AppColors.primary),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
      ),
    );
  }
}
