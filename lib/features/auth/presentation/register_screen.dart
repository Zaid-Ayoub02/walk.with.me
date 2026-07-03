import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/utils/validators.dart';
import '../../../data/repositories/local_walk_repository.dart';
import '../../../shared/widgets/app_button.dart';
import '../../../shared/widgets/app_text_field.dart';
import '../../../shared/widgets/design_shell.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _formKey = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _confirmPassword = TextEditingController();
  final _phone = TextEditingController();
  final _smsCode = TextEditingController();
  bool _usePhone = false;
  bool _phoneCodeSent = false;
  bool _hidePassword = true;
  bool _loading = false;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    _confirmPassword.dispose();
    _phone.dispose();
    _smsCode.dispose();
    super.dispose();
  }

  Future<void> _createAccount() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _loading = true);
    final messenger = ScaffoldMessenger.of(context);

    try {
      await context.read<LocalWalkRepository>().createAccount(
            email: _email.text.trim(),
            password: _password.text.trim(),
          );
      if (!mounted) return;
      Navigator.pop(context);
      messenger.showSnackBar(
        const SnackBar(content: Text('Welcome to Walk With Me!')),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.toString())),
      );
    }

    if (mounted) setState(() => _loading = false);
  }

  Future<void> _sendPhoneCode() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _loading = true);

    try {
      await context
          .read<LocalWalkRepository>()
          .sendPhoneVerification(_phone.text.trim());
      if (!mounted) return;
      setState(() => _phoneCodeSent = true);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Verification code sent')),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.toString())),
      );
    }

    if (mounted) setState(() => _loading = false);
  }

  Future<void> _confirmPhoneCode() async {
    if (_smsCode.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Enter the verification code')),
      );
      return;
    }
    setState(() => _loading = true);
    final messenger = ScaffoldMessenger.of(context);

    try {
      await context
          .read<LocalWalkRepository>()
          .confirmPhoneVerification(_smsCode.text.trim());
      if (!mounted) return;
      Navigator.pop(context);
      messenger.showSnackBar(
        const SnackBar(content: Text('Welcome to Walk With Me!')),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.toString())),
      );
    }

    if (mounted) setState(() => _loading = false);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: DesignShell(
        padding: EdgeInsets.zero,
        child: Form(
          key: _formKey,
          child: ListView(
            padding: EdgeInsets.zero,
            children: [
              ModernHeader(
                title: 'Create Account',
                subtitle:
                    'Profile setup comes after university email or phone verification.',
                trailing: IconButton(
                  onPressed: () => Navigator.pop(context),
                  icon: const Icon(Icons.arrow_back, color: Colors.white),
                ),
              ),
              Transform.translate(
                offset: const Offset(0, -24),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 34),
                  child: SectionCard(
                    title: 'Create Account',
                    children: [
                      SegmentedButton<bool>(
                        segments: const [
                          ButtonSegment(
                            value: false,
                            label: Text('University email'),
                            icon: Icon(Icons.email_outlined),
                          ),
                          ButtonSegment(
                            value: true,
                            label: Text('Phone number'),
                            icon: Icon(Icons.phone_outlined),
                          ),
                        ],
                        selected: {_usePhone},
                        onSelectionChanged: (value) {
                          setState(() {
                            _usePhone = value.first;
                            _phoneCodeSent = false;
                          });
                        },
                      ),
                      const SizedBox(height: 14),
                      if (!_usePhone) ...[
                        AppTextField(
                          controller: _email,
                          label: 'University email',
                          icon: Icons.email_outlined,
                          keyboardType: TextInputType.emailAddress,
                          validator: Validators.email,
                        ),
                        const SizedBox(height: 14),
                        TextFormField(
                          controller: _password,
                          obscureText: _hidePassword,
                          validator: Validators.password,
                          decoration: InputDecoration(
                            labelText: 'Password',
                            prefixIcon: const Icon(Icons.lock_outline),
                            suffixIcon: IconButton(
                              onPressed: () {
                                setState(() => _hidePassword = !_hidePassword);
                              },
                              icon: Icon(
                                _hidePassword
                                    ? Icons.visibility_outlined
                                    : Icons.visibility_off_outlined,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 14),
                        TextFormField(
                          controller: _confirmPassword,
                          obscureText: _hidePassword,
                          validator: (value) {
                            final passwordError = Validators.password(value);
                            if (passwordError != null) return passwordError;
                            if (value?.trim() != _password.text.trim()) {
                              return 'Passwords do not match.';
                            }
                            return null;
                          },
                          decoration: InputDecoration(
                            labelText: 'Confirm password',
                            prefixIcon: const Icon(Icons.lock_reset_outlined),
                            suffixIcon: IconButton(
                              onPressed: () {
                                setState(() => _hidePassword = !_hidePassword);
                              },
                              icon: Icon(
                                _hidePassword
                                    ? Icons.visibility_outlined
                                    : Icons.visibility_off_outlined,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 22),
                        AppButton(
                          text: 'Create Account',
                          icon: Icons.person_add_alt_1,
                          loading: _loading,
                          onPressed: _createAccount,
                        ),
                      ] else ...[
                        AppTextField(
                          controller: _phone,
                          label: 'Phone number with country code',
                          icon: Icons.phone_outlined,
                          keyboardType: TextInputType.phone,
                          validator: (value) => Validators.requiredField(
                            value,
                            'Phone number',
                          ),
                        ),
                        if (_phoneCodeSent) ...[
                          const SizedBox(height: 14),
                          AppTextField(
                            controller: _smsCode,
                            label: 'Verification code',
                            icon: Icons.pin_outlined,
                            keyboardType: TextInputType.number,
                          ),
                        ],
                        const SizedBox(height: 22),
                        AppButton(
                          text: _phoneCodeSent
                              ? 'Confirm phone code'
                              : 'Send verification code',
                          icon: _phoneCodeSent
                              ? Icons.verified_user_outlined
                              : Icons.sms_outlined,
                          loading: _loading,
                          onPressed: _phoneCodeSent
                              ? _confirmPhoneCode
                              : _sendPhoneCode,
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
