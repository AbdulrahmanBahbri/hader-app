import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:google_sign_in/google_sign_in.dart';
import '../models/user_model.dart';
import 'register_screen.dart';
import 'complete_profile_screen.dart';
import '../teacher/dashboard_screen.dart';
import '../student/dashboard_screen.dart';
import '../theme/app_theme.dart';
import '../widgets/animated_entrance.dart';
import '../widgets/app_shell.dart';
import '../widgets/custom_text_field.dart';
import '../widgets/primary_button.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _isLoading = false;
  String? _errorMessage;

  bool _showResendVerification = false;

  void _setError(String? msg) {
    if (mounted) setState(() => _errorMessage = msg);
  }

  Future<void> _resendVerificationEmail() async {
    final email = _emailController.text.trim();
    final password = _passwordController.text.trim();
    if (email.isEmpty || password.isEmpty) return;

    setState(() => _isLoading = true);
    try {
      // Re-authenticate to send the email
      final userCredential = await FirebaseAuth.instance.signInWithEmailAndPassword(
        email: email,
        password: password,
      );
      await userCredential.user?.sendEmailVerification();
      await FirebaseAuth.instance.signOut();
      
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('تم إرسال رابط التفعيل مجدداً. يرجى تفقد بريدك الإلكتروني.'),
            backgroundColor: Colors.green,
          ),
        );
      }
    } catch (e) {
      _setError('تعذّر إرسال رابط التفعيل. حاول تسجيل الدخول مجدداً.');
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _login() async {
    _setError(null);
    setState(() => _showResendVerification = false);
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isLoading = true);
    try {
      final userCredential =
          await FirebaseAuth.instance.signInWithEmailAndPassword(
        email: _emailController.text.trim(),
        password: _passwordController.text.trim(),
      );

      // if (!userCredential.user!.emailVerified) {
      //   await FirebaseAuth.instance.signOut();
      //   _setError('لم يتم تفعيل حسابك بعد. يرجى التحقق من بريدك الإلكتروني.');
      //   setState(() {
      //     _showResendVerification = true;
      //     _isLoading = false;
      //   });
      //   return;
      // }

      final doc = await FirebaseFirestore.instance
          .collection('users')
          .doc(userCredential.user!.uid)
          .get();

      if (!doc.exists) throw FirebaseAuthException(code: 'user-not-found');

      final userModel = UserModel.fromMap(doc.data()!, doc.id);
      if (mounted) _navigateByRole(userModel.role);
    } on FirebaseAuthException catch (e) {
      switch (e.code) {
        case 'user-not-found':
        case 'invalid-credential':
          _setError('البريد الإلكتروني أو كلمة المرور غير صحيحة');
          break;
        case 'wrong-password':
          _setError('كلمة المرور غير صحيحة');
          break;
        case 'invalid-email':
          _setError('صيغة البريد الإلكتروني غير صالحة');
          break;
        case 'too-many-requests':
          _setError('محاولات كثيرة، يرجى الانتظار قليلاً');
          break;
        default:
          _setError('تعذّر تسجيل الدخول، تحقق من بياناتك');
      }
    } catch (e) {
      _setError('تعذّر تسجيل الدخول، تحقق من بياناتك');
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _signInWithGoogle() async {
    _setError(null);
    setState(() => _isLoading = true);
    try {
      final GoogleSignInAccount? googleUser = await GoogleSignIn().signIn();
      if (googleUser == null) {
        if (mounted) setState(() => _isLoading = false);
        return;
      }

      final GoogleSignInAuthentication googleAuth =
          await googleUser.authentication;
      final credential = GoogleAuthProvider.credential(
        accessToken: googleAuth.accessToken,
        idToken: googleAuth.idToken,
      );

      final userCredential =
          await FirebaseAuth.instance.signInWithCredential(credential);
      final user = userCredential.user;

      if (user != null) {
        final doc = await FirebaseFirestore.instance
            .collection('users')
            .doc(user.uid)
            .get();

        if (!doc.exists) {
          if (mounted) {
            Navigator.pushReplacement(
              context,
              MaterialPageRoute(
                builder: (_) => CompleteProfileScreen(firebaseUser: user),
              ),
            );
          }
        } else {
          final userModel = UserModel.fromMap(doc.data()!, doc.id);
          if (mounted) _navigateByRole(userModel.role);
        }
      }
    } catch (e) {
      _setError('تعذّر تسجيل الدخول بواسطة Google');
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _resetPassword() async {
    final email = _emailController.text.trim();
    if (email.isEmpty) {
      _setError('يرجى إدخال البريد الإلكتروني لإعادة تعيين كلمة المرور');
      return;
    }
    _setError(null);
    setState(() => _isLoading = true);
    try {
      await FirebaseAuth.instance.sendPasswordResetEmail(email: email);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('تم إرسال الرابط، يرجى التحقق من البريد الوارد ومجلد Spam')),
        );
      }
    } on FirebaseAuthException catch (e) {
      if (e.code == 'user-not-found') {
        _setError('لا يوجد حساب مسجل بهذا البريد الإلكتروني');
      } else if (e.code == 'invalid-email') {
        _setError('صيغة البريد الإلكتروني غير صحيحة');
      } else {
        _setError('خطأ: ${e.message}');
      }
    } catch (e) {
      _setError('حدث خطأ: ${e.toString()}');
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _navigateByRole(String role) {
    if (role == 'teacher') {
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (_) => const TeacherDashboard()),
      );
    } else {
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (_) => const StudentDashboard()),
      );
    }
  }

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        body: AppShell(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 28),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 430),
                child: Column(
                  children: [
                    const AnimatedEntrance(
                      child: _BrandMark(),
                    ),
                    const SizedBox(height: 20),
                    AnimatedEntrance(
                      delay: 80,
                      child: GlassPanel(
                        child: Form(
                          key: _formKey,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Text(
                                'مرحباً بعودتك',
                                style: TextStyle(
                                  fontSize: 28,
                                  fontWeight: FontWeight.w900,
                                  color: context.ink,
                                ),
                              ),
                              const SizedBox(height: 8),
                              Text(
                                'سجّل دخولك وتابع حضورك ومحاضراتك بسهولة.',
                                style: TextStyle(
                                  fontSize: 14,
                                  color: context.muted,
                                  height: 1.5,
                                ),
                              ),
                              const SizedBox(height: 28),
                              CustomTextField(
                                controller: _emailController,
                                labelText: 'البريد الإلكتروني',
                                prefixIcon: Icons.email_outlined,
                                keyboardType: TextInputType.emailAddress,
                                validator: (v) {
                                  if (v == null || v.isEmpty) {
                                    return 'أدخل بريدك الإلكتروني';
                                  }
                                  final emailRegex =
                                      RegExp(r'^[^@]+@[^@]+\.[^@]+');
                                  if (!emailRegex.hasMatch(v)) {
                                    return 'صيغة البريد غير صالحة';
                                  }
                                  return null;
                                },
                              ),
                              const SizedBox(height: 14),
                              CustomTextField(
                                controller: _passwordController,
                                labelText: 'كلمة المرور',
                                prefixIcon: Icons.lock_outline,
                                obscureText: true,
                                validator: (v) {
                                  if (v == null || v.isEmpty) {
                                    return 'أدخل كلمة المرور';
                                  }
                                  return null;
                                },
                              ),
                              Align(
                                alignment: Alignment.centerLeft,
                                child: TextButton(
                                  onPressed: _isLoading ? null : _resetPassword,
                                  child: Text(
                                    'هل نسيت كلمة المرور؟',
                                    style: TextStyle(
                                      color: context.muted,
                                      fontSize: 13,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                              ),
                              AnimatedSwitcher(
                                duration: const Duration(milliseconds: 220),
                                child: _errorMessage == null
                                    ? const SizedBox(height: 18)
                                    : Padding(
                                        padding: const EdgeInsets.only(top: 14, bottom: 8),
                                        child: Column(
                                          children: [
                                            _InlineError(
                                              message: _errorMessage!,
                                            ),
                                            if (_showResendVerification) ...[
                                              const SizedBox(height: 8),
                                              TextButton(
                                                onPressed: _isLoading ? null : _resendVerificationEmail,
                                                child: const Text(
                                                  'إعادة إرسال رابط التفعيل',
                                                  style: TextStyle(
                                                    color: AppTheme.primary,
                                                    fontWeight: FontWeight.bold,
                                                  ),
                                                ),
                                              ),
                                            ],
                                          ],
                                        ),
                                      ),
                              ),
                              const SizedBox(height: 8),
                              PrimaryButton(
                                onPressed: _login,
                                text: 'دخول',
                                icon: Icons.arrow_back_rounded,
                                isLoading: _isLoading,
                              ),
                              const SizedBox(height: 18),
                              const _DividerLabel(),
                              const SizedBox(height: 18),
                              OutlinedButton(
                                onPressed:
                                    _isLoading ? null : _signInWithGoogle,
                                style: OutlinedButton.styleFrom(
                                  minimumSize: const Size(double.infinity, 54),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(18),
                                  ),
                                  side: const BorderSide(
                                    color: Color(0xFFE2E8F0),
                                    width: 1.2,
                                  ),
                                  backgroundColor: Colors.white,
                                ),
                                child: Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    SizedBox(
                                      width: 24,
                                      height: 24,
                                      child: Image.asset(
                                        'assets/google_logo.png',
                                      ),
                                    ),
                                    const SizedBox(width: 10),
                                      Text(
                                        'المتابعة بواسطة Google',
                                        style: const TextStyle(
                                          fontSize: 15,
                                          fontWeight: FontWeight.w800,
                                          color: Color(0xFF1E293B),
                                        ),
                                      ),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 20),
                              Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Text(
                                    'ليس لديك حساب؟',
                                    style: TextStyle(color: context.muted),
                                  ),
                                  TextButton(
                                    onPressed: () {
                                      Navigator.push(
                                        context,
                                        MaterialPageRoute(
                                          builder: (_) =>
                                              const RegisterScreen(),
                                        ),
                                      );
                                    },
                                    child: const Text(
                                      'إنشاء حساب',
                                      style: TextStyle(
                                        color: AppTheme.primary,
                                        fontWeight: FontWeight.w900,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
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

class _BrandMark extends StatelessWidget {
  const _BrandMark();

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Container(
          width: 88,
          height: 88,
          decoration: BoxDecoration(
            gradient: AppGradients.hero,
            shape: BoxShape.circle,
            boxShadow: [
              BoxShadow(
                color: AppTheme.primary.withValues(alpha: 0.26),
                blurRadius: 28,
                offset: const Offset(0, 16),
              ),
            ],
          ),
          child: const Icon(
            Icons.school_rounded,
            size: 44,
            color: Colors.white,
          ),
        ),
        const SizedBox(height: 12),
        Text(
          'حاضر',
          style: TextStyle(
            color: context.ink,
            fontSize: 32,
            fontWeight: FontWeight.w900,
          ),
        ),
      ],
    );
  }
}

class _InlineError extends StatelessWidget {
  final String message;

  const _InlineError({required this.message});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: AppTheme.amber.withValues(alpha: 0.13),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppTheme.amber.withValues(alpha: 0.35)),
      ),
      child: Row(
        children: [
          const Icon(Icons.info_outline_rounded,
              color: Color(0xFFA56600), size: 20),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              message,
              style: const TextStyle(
                color: Color(0xFF7A4B00),
                fontWeight: FontWeight.w700,
                fontSize: 13,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _DividerLabel extends StatelessWidget {
  const _DividerLabel();

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(child: Divider(color: context.ink.withValues(alpha: 0.1))),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: Text(
            'أو',
            style: TextStyle(color: context.muted, fontSize: 13),
          ),
        ),
        Expanded(child: Divider(color: context.ink.withValues(alpha: 0.1))),
      ],
    );
  }
}
