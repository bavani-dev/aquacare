import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../services/auth_service.dart';
import '../theme/app_theme.dart';

class AuthScreen extends StatefulWidget {
  final ThemeController themeController;

  const AuthScreen({super.key, required this.themeController});

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  final _auth = AuthService();
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _phone = TextEditingController();
  final _businessName = TextEditingController();
  final _city = TextEditingController();
  final _gst = TextEditingController();
  final _referral = TextEditingController();

  bool _isRegister = false;
  bool _isDealer = false;
  bool _obscure = true;
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _password.dispose();
    _phone.dispose();
    _businessName.dispose();
    _city.dispose();
    _gst.dispose();
    _referral.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_email.text.trim().isEmpty || _password.text.length < 6) {
      setState(() {
        _error = 'Enter a valid email and password (minimum 6 characters).';
      });
      return;
    }

    if (_isRegister && _isDealer && _businessName.text.trim().isEmpty) {
      setState(() {
        _error = 'Please enter your Dealer Business / Store Name.';
      });
      return;
    }

    setState(() {
      _busy = true;
      _error = null;
    });

    try {
      if (_isRegister) {
        await _auth.register(
          name: _name.text,
          email: _email.text,
          password: _password.text,
          phone: _phone.text,
          role: _isDealer ? 'Dealer' : 'Customer',
          businessName: _businessName.text,
          city: _city.text,
          gstNumber: _gst.text,
          appliedReferralCode: _referral.text,
        );
      } else {
        await _auth.login(
          email: _email.text,
          password: _password.text,
          expectedRole: _isDealer ? 'Dealer' : 'Customer',
        );
      }
    } on FirebaseAuthException catch (e) {
      setState(() => _error = e.message ?? e.code);
    } catch (e) {
      setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        foregroundColor: isDark ? Colors.white : AppTheme.primaryNavy,
        actions: [
          IconButton(
            tooltip: 'Toggle Dark Mode',
            onPressed: widget.themeController.toggle,
            icon: Icon(
              widget.themeController.isDark
                  ? Icons.light_mode
                  : Icons.dark_mode,
            ),
          ),
        ],
      ),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 440),
            child: Card(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Container(
                      width: 68,
                      height: 68,
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: [AppTheme.primaryNavy, AppTheme.aquaAccent],
                        ),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: const Icon(
                        Icons.water_drop,
                        color: Colors.white,
                        size: 38,
                      ),
                    ),
                    const SizedBox(height: 14),
                    const Text(
                      'AquaCare',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 28,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      _isRegister
                          ? (_isDealer
                              ? 'Apply for a Wholesale Dealer account'
                              : 'Create your Customer account')
                          : (_isDealer
                              ? 'Dealer Portal · Wholesale B2B Login'
                              : 'Customer Portal · Sign in to AquaCare'),
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.bodyMedium,
                    ),
                    const SizedBox(height: 18),
                    SegmentedButton<bool>(
                      segments: const [
                        ButtonSegment(
                          value: false,
                          label: Text('Customer'),
                          icon: Icon(Icons.person_outline),
                        ),
                        ButtonSegment(
                          value: true,
                          label: Text('Dealer (B2B)'),
                          icon: Icon(Icons.storefront_outlined),
                        ),
                      ],
                      selected: {_isDealer},
                      onSelectionChanged: (val) => setState(() {
                        _isDealer = val.first;
                        _error = null;
                      }),
                    ),
                    const SizedBox(height: 14),
                    if (_isRegister) ...[
                      TextField(
                        controller: _name,
                        decoration: const InputDecoration(
                          labelText: 'Full Name',
                          prefixIcon: Icon(Icons.person_outline),
                        ),
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        controller: _phone,
                        keyboardType: TextInputType.phone,
                        decoration: const InputDecoration(
                          labelText: 'Phone Number (for SMS/Order Alerts)',
                          prefixIcon: Icon(Icons.phone_outlined),
                        ),
                      ),
                      const SizedBox(height: 12),
                      if (_isDealer) ...[
                        TextField(
                          controller: _businessName,
                          decoration: const InputDecoration(
                            labelText: 'Business / Store Name *',
                            prefixIcon: Icon(Icons.business_outlined),
                          ),
                        ),
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            Expanded(
                              child: TextField(
                                controller: _city,
                                decoration: const InputDecoration(
                                  labelText: 'City',
                                  prefixIcon: Icon(Icons.location_city_outlined),
                                ),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: TextField(
                                controller: _gst,
                                decoration: const InputDecoration(
                                  labelText: 'GSTIN (Optional)',
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                      ],
                    ],
                    TextField(
                      controller: _email,
                      keyboardType: TextInputType.emailAddress,
                      decoration: const InputDecoration(
                        labelText: 'Email Address',
                        prefixIcon: Icon(Icons.email_outlined),
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: _password,
                      obscureText: _obscure,
                      decoration: InputDecoration(
                        labelText: 'Password',
                        prefixIcon: const Icon(Icons.lock_outline),
                        suffixIcon: IconButton(
                          onPressed: () => setState(() => _obscure = !_obscure),
                          icon: Icon(
                            _obscure ? Icons.visibility_off : Icons.visibility,
                          ),
                        ),
                      ),
                    ),
                    if (_isRegister && !_isDealer) ...[
                      const SizedBox(height: 12),
                      TextField(
                        controller: _referral,
                        textCapitalization: TextCapitalization.characters,
                        decoration: const InputDecoration(
                          labelText: 'Referral Code (Optional, e.g. AQUA-123456)',
                          prefixIcon: Icon(Icons.card_giftcard_outlined),
                        ),
                      ),
                    ],
                    if (_error != null) ...[
                      const SizedBox(height: 12),
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: Colors.red.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Text(
                          _error!,
                          style: const TextStyle(color: Colors.red, fontSize: 13),
                        ),
                      ),
                    ],
                    const SizedBox(height: 18),
                    FilledButton(
                      onPressed: _busy ? null : _submit,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 13),
                        child: Text(
                          _busy
                              ? 'Please wait...'
                              : _isRegister
                                  ? (_isDealer
                                      ? 'Submit Dealer Application'
                                      : 'Create Customer Account')
                                  : (_isDealer ? 'Dealer Login' : 'Customer Login'),
                        ),
                      ),
                    ),
                    const SizedBox(height: 6),
                    TextButton(
                      onPressed: () => setState(() {
                        _isRegister = !_isRegister;
                        _error = null;
                      }),
                      child: Text(
                        _isRegister
                            ? 'Already have an account? Sign In'
                            : 'New Customer or Dealer? Create Account',
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
