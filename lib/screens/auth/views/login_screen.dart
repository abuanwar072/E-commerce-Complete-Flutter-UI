import 'package:flutter/material.dart';
import 'package:shop/constants.dart';
import 'package:shop/route/route_constants.dart';
import 'package:shop/services/local_database.dart';
import 'package:shop/services/marketplace_state.dart';
import 'package:shop/services/supabase_service.dart';

import 'components/login_form.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key, this.redirectRoute, this.redirectArguments});

  final String? redirectRoute;
  final Object? redirectArguments;

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _phoneController = TextEditingController();
  final _otpController = TextEditingController();
  bool _isSubmitting = false;
  bool _usePhoneOtp = false;
  bool _otpSent = false;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    _phoneController.dispose();
    _otpController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_isSubmitting || !_formKey.currentState!.validate()) return;
    if (_usePhoneOtp && !SupabaseService.isConfigured) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('يتطلب تسجيل الهاتف ربط Supabase وإعداد مزود SMS.'),
        ),
      );
      return;
    }

    setState(() => _isSubmitting = true);
    bool authenticated;
    try {
      if (_usePhoneOtp && !_otpSent) {
        await SupabaseService.sendPhoneOtp(_phoneController.text);
        if (!mounted) return;
        setState(() => _otpSent = true);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('تم إرسال رمز التحقق إلى هاتفك.')),
        );
        return;
      }

      authenticated = _usePhoneOtp
          ? await SupabaseService.verifyPhoneOtp(
              _phoneController.text, _otpController.text)
          : SupabaseService.isConfigured
              ? await SupabaseService.signIn(
                  _emailController.text, _passwordController.text)
              : await LocalDatabase.instance.authenticateLocalUser(
                  _emailController.text, _passwordController.text);
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('تعذر تسجيل الدخول. حاول مجددًا.')),
      );
      return;
    } finally {
      if (mounted) {
        setState(() => _isSubmitting = false);
        if (!_usePhoneOtp) _passwordController.clear();
      }
    }

    if (!mounted) return;
    if (!authenticated) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('بيانات الدخول غير صحيحة أو الحساب موقوف'),
        ),
      );
      return;
    }
    if (SupabaseService.isConfigured) {
      await MarketplaceScope.of(context).refreshUserData();
      if (!mounted) return;
    }
    if (widget.redirectRoute != null) {
      Navigator.pushReplacementNamed(
        context,
        widget.redirectRoute!,
        arguments: widget.redirectArguments,
      );
    } else {
      Navigator.pushNamedAndRemoveUntil(
        context,
        entryPointScreenRoute,
        ModalRoute.withName(logInScreenRoute),
      );
    }
  }

  String? _validatePhone(String? value) {
    final phone = value?.trim() ?? '';
    if (!RegExp(r'^\+[1-9]\d{7,14}$').hasMatch(phone)) {
      return 'أدخل الرقم بالصيغة الدولية، مثال: +9665XXXXXXXX';
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SingleChildScrollView(
        child: Column(
          children: [
            Image.asset(
              "assets/images/login_dark.png",
              fit: BoxFit.cover,
            ),
            Padding(
              padding: const EdgeInsets.all(defaultPadding),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    "مرحباً بعودتك!",
                    style: Theme.of(context).textTheme.headlineSmall,
                  ),
                  const SizedBox(height: defaultPadding / 2),
                  Text(
                    _usePhoneOtp
                        ? "أدخل رقم هاتفك لاستلام رمز تحقق لمرة واحدة."
                        : "سجّل الدخول باستخدام بياناتك المسجلة.",
                  ),
                  const SizedBox(height: defaultPadding),
                  if (_usePhoneOtp)
                    Form(
                      key: _formKey,
                      child: Column(
                        children: [
                          TextFormField(
                            controller: _phoneController,
                            validator: _validatePhone,
                            keyboardType: TextInputType.phone,
                            textInputAction: _otpSent
                                ? TextInputAction.next
                                : TextInputAction.done,
                            decoration: const InputDecoration(
                              hintText: 'رقم الهاتف (+966...)',
                              prefixIcon: Icon(Icons.phone_outlined),
                            ),
                          ),
                          if (_otpSent) ...[
                            const SizedBox(height: defaultPadding),
                            TextFormField(
                              controller: _otpController,
                              validator: (value) =>
                                  value == null || value.trim().isEmpty
                                      ? 'أدخل رمز التحقق'
                                      : null,
                              keyboardType: TextInputType.number,
                              textInputAction: TextInputAction.done,
                              decoration: const InputDecoration(
                                hintText: 'رمز التحقق',
                                prefixIcon: Icon(Icons.lock_outline),
                              ),
                            ),
                            Align(
                              alignment: AlignmentDirectional.centerEnd,
                              child: TextButton(
                                onPressed: _isSubmitting
                                    ? null
                                    : () {
                                        setState(() {
                                          _otpSent = false;
                                          _otpController.clear();
                                        });
                                      },
                                child:
                                    const Text('تغيير الرقم / إعادة الإرسال'),
                              ),
                            ),
                          ],
                        ],
                      ),
                    )
                  else
                    LogInForm(
                      formKey: _formKey,
                      emailController: _emailController,
                      passwordController: _passwordController,
                    ),
                  if (!_usePhoneOtp)
                    Align(
                      child: TextButton(
                        child: const Text("نسيت كلمة المرور؟"),
                        onPressed: () {
                          Navigator.pushNamed(
                              context, passwordRecoveryScreenRoute);
                        },
                      ),
                    ),
                  const SizedBox(height: defaultPadding),
                  ElevatedButton(
                    onPressed: _isSubmitting ? null : _submit,
                    child: Text(
                      _isSubmitting
                          ? "جارٍ التحقق..."
                          : _usePhoneOtp && !_otpSent
                              ? "إرسال رمز التحقق"
                              : _usePhoneOtp
                                  ? "التحقق وتسجيل الدخول"
                                  : "تسجيل الدخول",
                    ),
                  ),
                  if (!SupabaseService.isConfigured) ...[
                    const SizedBox(height: defaultPadding / 2),
                    OutlinedButton.icon(
                      onPressed: _isSubmitting
                          ? null
                          : () {
                              setState(() {
                                _usePhoneOtp = false;
                                _otpSent = false;
                                _emailController.text =
                                    LocalDatabase.demoUserEmail;
                                _passwordController.text =
                                    LocalDatabase.demoUserPassword;
                              });
                            },
                      icon: const Icon(Icons.bolt_outlined),
                      label: const Text('تعبئة حساب التجربة'),
                    ),
                  ],
                  Center(
                    child: TextButton(
                      onPressed: _isSubmitting
                          ? null
                          : () {
                              setState(() {
                                _usePhoneOtp = !_usePhoneOtp;
                                _otpSent = false;
                                _otpController.clear();
                              });
                            },
                      child: Text(
                        _usePhoneOtp
                            ? 'الدخول بالبريد وكلمة المرور'
                            : 'الدخول برقم الهاتف ورمز التحقق',
                      ),
                    ),
                  ),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Text("ليس لديك حساب؟"),
                      TextButton(
                        onPressed: () {
                          Navigator.pushNamed(context, signUpScreenRoute);
                        },
                        child: const Text("إنشاء حساب"),
                      )
                    ],
                  ),
                ],
              ),
            )
          ],
        ),
      ),
    );
  }
}
