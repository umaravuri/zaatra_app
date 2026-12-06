/// `savedDetails` from `GET /api/auth/customer/saved-details`.
/// The backend returns empty strings for missing values and `country`
/// "India" by default; fields are kept exactly as received.
class SavedGuestDetails {
  final String fullName;
  final String lastName;
  final String email;
  final String phone;
  final String pincode;
  final String city;
  final String country;

  const SavedGuestDetails({
    required this.fullName,
    required this.lastName,
    required this.email,
    required this.phone,
    required this.pincode,
    required this.city,
    required this.country,
  });

  factory SavedGuestDetails.fromJson(Map<String, dynamic> j) {
    String s(String k) => j[k]?.toString() ?? '';
    return SavedGuestDetails(
      fullName: s('fullName'),
      lastName: s('lastName'),
      email: s('email'),
      phone: s('phone'),
      pincode: s('pincode'),
      city: s('city'),
      country: s('country'),
    );
  }
}
