class UserProfile {
  final String uid;
  final String name;
  final String email;
  final String phone;
  final String role; // Customer, Dealer, Admin
  final String dealerStatus; // None, Pending, Approved, Rejected
  final String businessName;
  final String city;
  final String gstNumber;
  final String address;
  final double? lat;
  final double? lng;
  final String referralCode;
  final int referralCredits;

  const UserProfile({
    required this.uid,
    required this.name,
    required this.email,
    this.phone = '',
    this.role = 'Customer',
    this.dealerStatus = 'None',
    this.businessName = '',
    this.city = '',
    this.gstNumber = '',
    this.address = '',
    this.lat,
    this.lng,
    this.referralCode = '',
    this.referralCredits = 0,
  });

  bool get isDealer => role.toLowerCase() == 'dealer';
  bool get isApprovedDealer => isDealer && dealerStatus == 'Approved';

  factory UserProfile.fromMap(String uid, Map<String, dynamic> data) {
    return UserProfile(
      uid: uid,
      name: (data['name'] as String?) ?? 'AquaCare User',
      email: (data['email'] as String?) ?? '',
      phone: (data['phone'] as String?) ?? '',
      role: (data['role'] as String?) ?? 'Customer',
      dealerStatus: (data['dealerStatus'] as String?) ?? 'None',
      businessName: (data['businessName'] as String?) ?? '',
      city: (data['city'] as String?) ?? '',
      gstNumber: (data['gstNumber'] as String?) ?? '',
      address: (data['address'] as String?) ?? '',
      lat: (data['lat'] as num?)?.toDouble(),
      lng: (data['lng'] as num?)?.toDouble(),
      referralCode: (data['referralCode'] as String?) ??
          'AQUA-${uid.substring(0, uid.length >= 6 ? 6 : uid.length).toUpperCase()}',
      referralCredits: (data['referralCredits'] as num?)?.toInt() ?? 0,
    );
  }
}
