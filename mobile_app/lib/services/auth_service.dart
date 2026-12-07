import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class AuthService {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  Stream<User?> get authStateChanges => _auth.authStateChanges();
  User? get currentUser => _auth.currentUser;

  Future<UserCredential> login({
    required String email,
    required String password,
    required String expectedRole, // 'Customer' or 'Dealer'
  }) async {
    final cred = await _auth.signInWithEmailAndPassword(
      email: email.trim(),
      password: password.trim(),
    );
    final uid = cred.user!.uid;

    try {
      final userDoc = await _db.collection('users').doc(uid).get();
      final dealerDoc = await _db.collection('dealers').doc(uid).get();
      final storedRole = (userDoc.data()?['role'] as String?) ??
          (dealerDoc.exists ? 'Dealer' : 'Customer');
      final isDealerAccount = storedRole.toLowerCase() == 'dealer' || dealerDoc.exists;

      if (expectedRole == 'Dealer' && !isDealerAccount) {
        await _auth.signOut();
        throw Exception(
          'This account is registered as a Customer. Switch to Customer Login or register a Dealer account.',
        );
      }
      if (expectedRole == 'Customer' && isDealerAccount) {
        await _auth.signOut();
        throw Exception(
          'This is a Dealer (B2B) account. Please switch to the Dealer (B2B) Login tab.',
        );
      }
    } catch (e) {
      if (e is Exception && e.toString().contains('registered as a Customer') ||
          e.toString().contains('Dealer (B2B) account')) {
        rethrow;
      }
    }

    return cred;
  }

  Future<UserCredential> register({
    required String name,
    required String email,
    required String password,
    required String phone,
    required String role, // 'Customer' or 'Dealer'
    String businessName = '',
    String city = '',
    String gstNumber = '',
    String appliedReferralCode = '',
  }) async {
    final credential = await _auth.createUserWithEmailAndPassword(
      email: email.trim(),
      password: password.trim(),
    );
    final user = credential.user!;
    final cleanName = name.trim().isEmpty
        ? (role == 'Dealer' ? 'AquaCare Partner' : 'AquaCare Customer')
        : name.trim();
    await user.updateDisplayName(cleanName);

    final ownReferralCode =
        'AQUA-${user.uid.substring(0, 6).toUpperCase()}';
    final hasValidReferral =
        appliedReferralCode.trim().toUpperCase().startsWith('AQUA-');

    final isDealer = role == 'Dealer';

    await _db.collection('users').doc(user.uid).set({
      'uid': user.uid,
      'name': cleanName,
      'email': email.trim(),
      'phone': phone.trim(),
      'role': isDealer ? 'Dealer' : 'Customer',
      'dealerStatus': isDealer ? 'Pending' : 'None',
      'businessName': businessName.trim(),
      'city': city.trim(),
      'gstNumber': gstNumber.trim(),
      'referralCode': ownReferralCode,
      'referralCredits': hasValidReferral ? 250 : 0,
      'referredBy': hasValidReferral ? appliedReferralCode.trim().toUpperCase() : '',
      'createdAt': FieldValue.serverTimestamp(),
    });

    if (isDealer) {
      await _db.collection('dealers').doc(user.uid).set({
        'uid': user.uid,
        'name': cleanName,
        'businessName':
            businessName.trim().isEmpty ? cleanName : businessName.trim(),
        'email': email.trim(),
        'phone': phone.trim(),
        'city': city.trim().isEmpty ? 'India' : city.trim(),
        'gstNumber': gstNumber.trim(),
        'status': 'Pending',
        'createdAt': FieldValue.serverTimestamp(),
      });
    }

    await _db.collection('notifications').add({
      'userId': user.uid,
      'title': isDealer
          ? 'Dealer Application Submitted'
          : 'Welcome to AquaCare!',
      'body': isDealer
          ? 'Your wholesale dealer application is under review. You will unlock wholesale pricing once Admin approves.'
          : hasValidReferral
              ? 'Account created with ₹250 referral welcome credit! Explore 50+ purifiers & spares.'
              : 'Your AquaCare account is ready. Explore 50+ water purifiers, filters & spares.',
      'type': isDealer ? 'dealer' : 'system',
      'referenceId': user.uid,
      'read': false,
      'createdAt': FieldValue.serverTimestamp(),
    });

    return credential;
  }

  Future<void> signOut() => _auth.signOut();
}
