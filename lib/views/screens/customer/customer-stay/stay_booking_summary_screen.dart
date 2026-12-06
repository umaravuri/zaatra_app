import 'package:flutter/material.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../models/stay_models.dart';
import '../../../../services/stay_api_service.dart';
import '../../../widgets/customer_booking_widgets.dart';
import 'stay_booking_confirmed_screen.dart';

class StayBookingSummaryScreen extends StatefulWidget {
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
  final String ratePlan;
  final String fullName;
  final String lastName;
  final String email;
  final String phone;
  final String pincode;
  final String city;
  final String country;
  final String purpose;
  final bool saveForFutureBooking;
  final String checkInTime;

  const StayBookingSummaryScreen({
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
    required this.ratePlan,
    required this.fullName,
    required this.lastName,
    required this.email,
    required this.phone,
    required this.pincode,
    required this.city,
    required this.country,
    required this.purpose,
    required this.saveForFutureBooking,
    required this.checkInTime,
  });

  @override
  State<StayBookingSummaryScreen> createState() => _StayBookingSummaryScreenState();
}

class _StayBookingSummaryScreenState extends State<StayBookingSummaryScreen> {
  final _couponCtrl = TextEditingController();
  StayCalculationResult? _calc;
  bool _isCalculating = true;
  bool _isSubmitting = false;
  String? _calcError;
  String _appliedCoupon = '';
  String _paymentMethod = 'UPI';

  @override
  void initState() {
    super.initState();
    _calculateQuote();
  }

  Future<void> _calculateQuote({String couponCode = ''}) async {
    setState(() {
      _isCalculating = true;
      _calcError = null;
    });
    try {
      final res = await StayApiService.calculateStay(
        propertyId: widget.propertyId,
        checkIn: widget.checkInIso,
        checkOut: widget.checkOutIso,
        selectedUnits: widget.selectedUnits,
        couponCode: couponCode,
      );
      if (!mounted) return;
      setState(() {
        _calc = res;
        _appliedCoupon = couponCode;
        _isCalculating = false;
      });
      if (couponCode.isNotEmpty && res.couponMessage != null && res.couponMessage!.isNotEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(res.couponMessage!)),
        );
      }
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _calcError = e.toString();
        _isCalculating = false;
      });
    }
  }

  Future<void> _confirmAndPay() async {
    if (_isSubmitting) return;
    setState(() => _isSubmitting = true);
    try {
      final result = await StayApiService.createStayBooking(
        propertyId: widget.propertyId,
        checkIn: widget.checkInIso,
        checkOut: widget.checkOutIso,
        adults: widget.adultsCount,
        children: widget.childrenCount,
        rooms: widget.roomsCount,
        travellingWithPets: widget.hasPets,
        selectedUnits: widget.selectedUnits,
        fullName: widget.fullName,
        lastName: widget.lastName,
        email: widget.email,
        phone: widget.phone,
        pincode: widget.pincode,
        city: widget.city,
        country: widget.country,
        purpose: widget.purpose,
        saveForFutureBooking: widget.saveForFutureBooking,
        paymentMethod: _paymentMethod,
        checkInTime: widget.checkInTime,
        couponCode: _appliedCoupon,
      );
      if (!mounted) return;
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (_) => StayBookingConfirmedScreen(
            propertyTitle: widget.propertyTitle,
            roomTitle: widget.roomTitle,
            guestName: '${widget.fullName} ${widget.lastName}'.trim(),
            bookingResult: result,
          ),
        ),
      );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Booking failed: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  @override
  void dispose() {
    _couponCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: CustomerAppBar(title: 'Booking Summary', subtitle: widget.propertyTitle),
      body: _isCalculating
          ? const Center(child: CircularProgressIndicator())
          : _calcError != null || _calc == null
              ? Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Text('Failed to calculate stay quote'),
                      const SizedBox(height: 8),
                      ElevatedButton(
                        onPressed: () => _calculateQuote(couponCode: _appliedCoupon),
                        child: const Text('Retry'),
                      ),
                    ],
                  ),
                )
              : Column(
                  children: [
                    Expanded(
                      child: ListView(
                        padding: const EdgeInsets.all(16),
                        children: [
                          _buildCard(
                            title: widget.propertyTitle,
                            children: [
                              Text('${widget.roomTitle} • ${widget.ratePlan}',
                                  style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600)),
                              const SizedBox(height: 4),
                              Text('${widget.checkInIso} → ${widget.checkOutIso} (${_calc!.nights} Nights)',
                                  style: const TextStyle(fontSize: 12.5, color: AppColors.textSecondary)),
                              const SizedBox(height: 4),
                              Text('Guest: ${widget.fullName} ${widget.lastName} (${widget.phone})',
                                  style: const TextStyle(fontSize: 12.5, color: AppColors.textSecondary)),
                            ],
                          ),
                          const SizedBox(height: 16),
                          _buildCard(
                            title: 'Promo Code',
                            children: [
                              Row(
                                children: [
                                  Expanded(
                                    child: TextField(
                                      controller: _couponCtrl,
                                      decoration: InputDecoration(
                                        hintText: 'Enter coupon code',
                                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                                        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  ElevatedButton(
                                    onPressed: () => _calculateQuote(couponCode: _couponCtrl.text.trim()),
                                    style: ElevatedButton.styleFrom(backgroundColor: AppColors.primary, foregroundColor: Colors.white),
                                    child: const Text('Apply'),
                                  ),
                                ],
                              ),
                            ],
                          ),
                          const SizedBox(height: 16),
                          _buildCard(
                            title: 'Price Breakdown',
                            children: [
                              _priceRow('Room Price (${_calc!.nights} nights, ${_calc!.rooms} room(s))', _calc!.roomPriceTotal),
                              _priceRow('Taxes & Charges (${_calc!.taxPercent.toStringAsFixed(0)}%)', _calc!.taxesAndCharges),
                              if (_calc!.discountAmount > 0)
                                _priceRow('Coupon Discount', -_calc!.discountAmount, isDiscount: true),
                              const Divider(height: 20),
                              _priceRow('Total Amount', _calc!.totalAmount, isBold: true),
                              const SizedBox(height: 8),
                              _priceRow('Advance Payable Now (${_calc!.advancePercentage.toStringAsFixed(0)}%)', _calc!.advanceAmount, isBold: true),
                              _priceRow('Remaining at Property', _calc!.remainingAmount),
                            ],
                          ),
                          const SizedBox(height: 16),
                          _buildCard(
                            title: 'Payment Method',
                            children: [
                              Wrap(
                                spacing: 8,
                                children: ['UPI', 'CARD', 'NETBANKING', 'PAY_AT_PROPERTY'].map((m) {
                                  final selected = _paymentMethod == m;
                                  return ChoiceChip(
                                    label: Text(m.replaceAll('_', ' ')),
                                    selected: selected,
                                    selectedColor: AppColors.primaryBackground,
                                    onSelected: (_) => setState(() => _paymentMethod = m),
                                  );
                                }).toList(),
                              ),
                            ],
                          ),
                        ],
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
                          onPressed: _isSubmitting ? null : _confirmAndPay,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.primary,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(vertical: 14),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                          ),
                          child: _isSubmitting
                              ? const SizedBox(
                                  height: 20,
                                  width: 20,
                                  child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
                                )
                              : Text(
                                  'Confirm & Pay ₹${_calc!.advanceAmount.toStringAsFixed(0)}',
                                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                                ),
                        ),
                      ),
                    ),
                  ],
                ),
    );
  }

  Widget _buildCard({required String title, required List<Widget> children}) {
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
          const SizedBox(height: 10),
          ...children,
        ],
      ),
    );
  }

  Widget _priceRow(String label, double amount, {bool isBold = false, bool isDiscount = false}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: TextStyle(fontSize: 13.5, fontWeight: isBold ? FontWeight.bold : FontWeight.normal)),
          Text(
            '${isDiscount ? '-' : ''}₹${amount.abs().toStringAsFixed(0)}',
            style: TextStyle(
              fontSize: 13.5,
              fontWeight: isBold ? FontWeight.bold : FontWeight.w600,
              color: isDiscount ? Colors.green : (isBold ? AppColors.primary : AppColors.textPrimary),
            ),
          ),
        ],
      ),
    );
  }
}
