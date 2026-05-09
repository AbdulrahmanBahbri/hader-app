import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/user_model.dart';
import '../student/dashboard_screen.dart';
import '../teacher/dashboard_screen.dart';
import '../theme/app_theme.dart';
import '../widgets/animated_entrance.dart';
import '../widgets/app_shell.dart';
import '../widgets/custom_text_field.dart';
import '../widgets/primary_button.dart';
import '../widgets/role_selector.dart';

class CompleteProfileScreen extends StatefulWidget {
  final User firebaseUser;

  const CompleteProfileScreen({super.key, required this.firebaseUser});

  @override
  State<CompleteProfileScreen> createState() => _CompleteProfileScreenState();
}

class _CompleteProfileScreenState extends State<CompleteProfileScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  String _selectedRole = 'student';
  bool _isLoading = false;

  Future<void> _saveProfile() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isLoading = true);
    try {
      final userModel = UserModel(
        id: widget.firebaseUser.uid,
        name: _nameController.text.trim(),
        email: widget.firebaseUser.email ?? '',
        role: _selectedRole,
        createdAt: DateTime.now(),
      );

      await FirebaseFirestore.instance
          .collection('users')
          .doc(widget.firebaseUser.uid)
          .set(userModel.toMap());

      if (mounted) {
        Navigator.pushAndRemoveUntil(
          context,
          MaterialPageRoute(
            builder: (_) => _selectedRole == 'teacher'
                ? const TeacherDashboard()
                : const StudentDashboard(),
          ),
          (route) => false,
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('حدث خطأ: $e'),
            backgroundColor: AppTheme.danger,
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
                child: AnimatedEntrance(
                  child: GlassPanel(
                    child: Form(
                      key: _formKey,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Center(
                            child: Container(
                              padding: const EdgeInsets.all(5),
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                gradient: AppGradients.hero,
                                boxShadow: [
                                  BoxShadow(
                                    color: AppTheme.primary
                                        .withValues(alpha: 0.22),
                                    blurRadius: 26,
                                    offset: const Offset(0, 14),
                                  ),
                                ],
                              ),
                              child: CircleAvatar(
                                radius: 42,
                                backgroundColor: Colors.white,
                                backgroundImage:
                                    widget.firebaseUser.photoURL != null
                                        ? NetworkImage(
                                            widget.firebaseUser.photoURL!,
                                          )
                                        : null,
                                child: widget.firebaseUser.photoURL == null
                                    ? Icon(
                                        Icons.person_rounded,
                                        size: 46,
                                        color: AppTheme.primary,
                                      )
                                    : null,
                              ),
                            ),
                          ),
                          SizedBox(height: 22),
                          Text(
                            'أكمل بياناتك',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 28,
                              fontWeight: FontWeight.w900,
                              color: context.ink,
                            ),
                          ),
                          SizedBox(height: 8),
                          Text(
                            'آخر خطوة، عرّفنا عليك واختر مساحة العمل المناسبة لك.',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 14,
                              color: context.muted,
                              height: 1.5,
                            ),
                          ),
                          SizedBox(height: 30),
                          CustomTextField(
                            controller: _nameController,
                            labelText: 'الاسم الكامل',
                            hintText: 'أدخل اسمك كما في الكشف',
                            prefixIcon: Icons.person_outline_rounded,
                            validator: (v) {
                              if (v == null || v.trim().isEmpty) {
                                return 'الاسم مطلوب';
                              }
                              if (v.trim().length < 3) return 'الاسم قصير جداً';
                              return null;
                            },
                          ),
                          SizedBox(height: 22),
                          Text(
                            'نوع الحساب',
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w900,
                              color: context.ink,
                            ),
                          ),
                          SizedBox(height: 10),
                          RoleSelector(
                            selectedRole: _selectedRole,
                            onChanged: (role) =>
                                setState(() => _selectedRole = role),
                          ),
                          SizedBox(height: 30),
                          PrimaryButton(
                            onPressed: _saveProfile,
                            text: 'حفظ والمتابعة',
                            icon: Icons.check_circle_outline_rounded,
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
      ),
    );
  }
}
