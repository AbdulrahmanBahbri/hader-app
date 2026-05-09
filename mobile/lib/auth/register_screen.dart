import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/user_model.dart';
import 'login_screen.dart';
import '../student/dashboard_screen.dart';
import '../teacher/dashboard_screen.dart';
import '../theme/app_theme.dart';
import '../widgets/animated_entrance.dart';
import '../widgets/app_shell.dart';
import '../widgets/custom_text_field.dart';
import '../widgets/primary_button.dart';
import '../widgets/role_selector.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  String _selectedRole = 'student';
  bool _isLoading = false;

  Future<void> _register() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isLoading = true);
    try {
      final userCredential =
          await FirebaseAuth.instance.createUserWithEmailAndPassword(
        email: _emailController.text.trim(),
        password: _passwordController.text.trim(),
      );

      final user = userCredential.user;
      if (user != null) {
        final userModel = UserModel(
          id: user.uid,
          name: _nameController.text.trim(),
          email: user.email!,
          role: _selectedRole,
          createdAt: DateTime.now(),
        );
        await FirebaseFirestore.instance
            .collection('users')
            .doc(user.uid)
            .set(userModel.toMap());

        await user.sendEmailVerification();
        await FirebaseAuth.instance.signOut();

        if (mounted) {
          showDialog(
            context: context,
            barrierDismissible: false,
            builder: (context) => AlertDialog(
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
              title: const Text('تأكيد البريد الإلكتروني', textAlign: TextAlign.right),
              content: Text(
                'لقد أرسلنا رابط تحقق إلى:\n${user.email}\n\nيرجى النقر على الرابط لتفعيل حسابك لتتمكن من تسجيل الدخول.',
                textAlign: TextAlign.right,
              ),
              actionsAlignment: MainAxisAlignment.center,
              actions: [
                PrimaryButton(
                  onPressed: () {
                    Navigator.pushAndRemoveUntil(
                      context,
                      MaterialPageRoute(builder: (_) => const LoginScreen()),
                      (route) => false,
                    );
                  },
                  text: 'حسناً، سأتحقق الآن',
                ),
              ],
            ),
          );
        }
      }
    } on FirebaseAuthException catch (e) {
      debugPrint('Firebase Auth Error: ${e.code} - ${e.message}');
      String errorMsg;
      switch (e.code) {
        case 'weak-password':
          errorMsg = 'كلمة المرور ضعيفة جداً';
          break;
        case 'email-already-in-use':
          errorMsg = 'البريد الإلكتروني مستخدم بالفعل';
          break;
        case 'invalid-email':
          errorMsg = 'البريد الإلكتروني غير صالح';
          break;
        case 'operation-not-allowed':
          errorMsg =
              'تسجيل الحسابات معطل. يرجى تفعيل Email/Password في Firebase Console';
          break;
        default:
          errorMsg = 'خطأ: ${e.message}';
      }
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(errorMsg),
            backgroundColor: AppTheme.danger,
            duration: const Duration(seconds: 5),
          ),
        );
      }
    } catch (e) {
      debugPrint('General Error: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('خطأ: $e'),
            backgroundColor: AppTheme.danger,
            duration: const Duration(seconds: 5),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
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
          child: Column(
            children: [
              AppBar(
                leading: BackButton(color: context.ink),
              ),
              Expanded(
                child: Center(
                  child: SingleChildScrollView(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 24, vertical: 18),
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 430),
                      child: AnimatedEntrance(
                        child: GlassPanel(
                          child: Form(
                            key: _formKey,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                const _ScreenIcon(),
                                SizedBox(height: 18),
                                Text(
                                  'حساب جديد',
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    fontSize: 28,
                                    fontWeight: FontWeight.w900,
                                    color: context.ink,
                                  ),
                                ),
                                SizedBox(height: 8),
                                Text(
                                  'اختر دورك وأدخل بياناتك لتبدأ تجربة حضور أذكى.',
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    fontSize: 14,
                                    color: context.muted,
                                    height: 1.5,
                                  ),
                                ),
                                SizedBox(height: 28),
                                CustomTextField(
                                  controller: _nameController,
                                  labelText: 'الاسم الكامل',
                                  prefixIcon: Icons.person_outline_rounded,
                                  validator: (v) =>
                                      v!.trim().isEmpty ? 'مطلوب' : null,
                                ),
                                SizedBox(height: 14),
                                CustomTextField(
                                  controller: _emailController,
                                  labelText: 'البريد الإلكتروني',
                                  prefixIcon: Icons.email_outlined,
                                  keyboardType: TextInputType.emailAddress,
                                  validator: (v) {
                                    if (v == null || v.isEmpty) {
                                      return 'الرجاء إدخال البريد الإلكتروني';
                                    }
                                    final emailRegex =
                                        RegExp(r'^[^@]+@[^@]+\.[^@]+');
                                    if (!emailRegex.hasMatch(v)) {
                                      return 'بريد إلكتروني غير صالح';
                                    }
                                    return null;
                                  },
                                ),
                                SizedBox(height: 14),
                                CustomTextField(
                                  controller: _passwordController,
                                  labelText: 'كلمة المرور',
                                  prefixIcon: Icons.lock_outline_rounded,
                                  obscureText: true,
                                  validator: (v) => v!.length < 6
                                      ? 'كلمة المرور قصيرة (6 على الأقل)'
                                      : null,
                                ),
                                SizedBox(height: 22),
                                Text(
                                  'نوع الحساب',
                                  style: TextStyle(
                                    color: context.ink,
                                    fontWeight: FontWeight.w900,
                                  ),
                                ),
                                SizedBox(height: 10),
                                RoleSelector(
                                  selectedRole: _selectedRole,
                                  onChanged: (role) =>
                                      setState(() => _selectedRole = role),
                                ),
                                SizedBox(height: 28),
                                PrimaryButton(
                                  onPressed: _register,
                                  text: 'إنشاء حساب',
                                  icon: Icons.person_add_alt_rounded,
                                  isLoading: _isLoading,
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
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

class _ScreenIcon extends StatelessWidget {
  const _ScreenIcon();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Container(
        width: 78,
        height: 78,
        decoration: BoxDecoration(
          gradient: AppGradients.success,
          borderRadius: BorderRadius.circular(24),
          boxShadow: [
            BoxShadow(
              color: AppTheme.mint.withValues(alpha: 0.24),
              blurRadius: 26,
              offset: const Offset(0, 14),
            ),
          ],
        ),
        child: Icon(Icons.verified_user_rounded,
            color: Colors.white, size: 38),
      ),
    );
  }
}
