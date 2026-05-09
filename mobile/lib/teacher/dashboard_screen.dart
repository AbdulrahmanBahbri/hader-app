import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../models/class_model.dart';
import '../theme/app_theme.dart';
import 'create_class_screen.dart';
import 'lecture_qr_screen.dart';
import 'class_details_screen.dart';
import 'package:image_picker/image_picker.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'dart:io';
import '../auth/login_screen.dart';
import '../components/hero_card.dart';
import '../components/profile_header.dart';
import '../components/teacher_class_card.dart';
class TeacherDashboard extends StatefulWidget {
  const TeacherDashboard({super.key});

  @override
  State<TeacherDashboard> createState() => _TeacherDashboardState();
}

class _TeacherDashboardState extends State<TeacherDashboard> {
  int _selectedIndex = 0;

  final Color primaryColor = AppTheme.primary;
  final Color primaryDark = AppTheme.primaryDark;
  Color get backgroundColor => Theme.of(context).scaffoldBackgroundColor;
  Color get surfaceColor => Theme.of(context).cardColor;
  Color get textPrimary => context.ink;
  Color get textSecondary => context.muted;

  final Map<int, String> _weekdayArabic = {
    1: 'الإثنين', 2: 'الثلاثاء', 3: 'الأربعاء', 4: 'الخميس', 5: 'الجمعة', 6: 'السبت', 7: 'الأحد',
  };

  String _teacherName = '...';
  String? _profileImageUrl;
  bool _isUploadingProfilePic = false;
  @override
  void initState() {
    super.initState();
    _fetchTeacherName();
  }

  Future<void> _fetchTeacherName() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user != null) {
      final doc = await FirebaseFirestore.instance.collection('users').doc(user.uid).get();
      if (doc.exists && mounted) {
        setState(() {
          _teacherName = doc.data()!['name'] ?? 'معلم';
          _profileImageUrl = doc.data()!['profileImageUrl'];
        });
      }
    }
  }

  Future<void> _uploadProfilePicture() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    final picker = ImagePicker();
    final pickedFile = await picker.pickImage(source: ImageSource.gallery, imageQuality: 50);

    if (pickedFile == null) return;

    setState(() {
      _isUploadingProfilePic = true;
    });

    try {
      final file = File(pickedFile.path);
      final ref = FirebaseStorage.instance.ref().child('profile_images').child('${user.uid}.jpg');
      
      final uploadTask = ref.putFile(file);
      final snapshot = await uploadTask.whenComplete(() => {});
      final url = await snapshot.ref.getDownloadURL();

      await FirebaseFirestore.instance.collection('users').doc(user.uid).update({
        'profileImageUrl': url,
      });

      if (mounted) {
        setState(() {
          _profileImageUrl = url;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('تم تحديث الصورة بنجاح!'), backgroundColor: Colors.green),
        );
      }
    } on FirebaseException catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('خطأ في قاعدة البيانات: ${e.message ?? e.code}'), backgroundColor: Colors.red),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('خطأ في رفع الصورة: $e'), backgroundColor: Colors.red),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isUploadingProfilePic = false;
        });
      }
    }
  }

  void _logout() async {
    await FirebaseAuth.instance.signOut();
    if (!mounted) return;
    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(builder: (_) => const LoginScreen()),
      (route) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      return Center(child: Text('Not logged in'));
    }

    Widget body;
    switch (_selectedIndex) {
      case 0:
        body = _buildHomeView(user);
        break;
      case 1:
        body = _buildStudentsView(user);
        break;
      case 2:
        body = _buildReportsView(user);
        break;
      case 3:
        body = _buildSettingsView(user);
        break;
      default:
        body = _buildHomeView(user);
    }

    body = AnimatedSwitcher(
      duration: const Duration(milliseconds: 180),
      switchInCurve: Curves.easeOutCubic,
      switchOutCurve: Curves.easeInCubic,
      transitionBuilder: (child, animation) {
        final fade = CurvedAnimation(parent: animation, curve: Curves.easeOut);
        final slide = Tween<Offset>(
          begin: const Offset(0, 0.03),
          end: Offset.zero,
        ).animate(animation);
        return FadeTransition(
          opacity: fade,
          child: SlideTransition(position: slide, child: child),
        );
      },
      child: KeyedSubtree(
        key: ValueKey(_selectedIndex),
        child: RepaintBoundary(child: body),
      ),
    );

    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: isDark ? const Color(0xFF080B14) : const Color(0xFFF8F7FF),
        body: SafeArea(
          bottom: false,
          child: Stack(
            children: [
              // ═══ Gradient background ═══
              Positioned.fill(
                child: Container(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topRight,
                      end: Alignment.bottomLeft,
                      colors: isDark
                          ? [const Color(0xFF0C0A1A), const Color(0xFF0A0A10)]
                          : [const Color(0xFFFFFBF5), const Color(0xFFFFF5FD)],
                    ),
                  ),
                ),
              ),
              Positioned(
                top: 0,
                right: 0,
                child: IgnorePointer(
                  child: Container(
                    width: 220,
                    height: 220,
                    decoration: BoxDecoration(
                      borderRadius: const BorderRadius.only(
                        bottomLeft: Radius.circular(220),
                      ),
                      gradient: LinearGradient(
                        begin: Alignment.topRight,
                        end: Alignment.bottomLeft,
                        colors: [
                          const Color(0xFFFF6B35).withValues(alpha: isDark ? 0.85 : 0.55),
                          const Color(0xFFF59E0B).withValues(alpha: isDark ? 0.45 : 0.25),
                          const Color(0xFFFF6B35).withValues(alpha: 0.0),
                        ],
                        stops: const [0.0, 0.5, 1.0],
                      ),
                    ),
                  ),
                ),
              ),
              Positioned(
                top: 0,
                right: 0,
                child: IgnorePointer(
                  child: Container(
                    width: 120,
                    height: 120,
                    decoration: BoxDecoration(
                      borderRadius: const BorderRadius.only(
                        bottomLeft: Radius.circular(120),
                      ),
                      gradient: LinearGradient(
                        begin: Alignment.topRight,
                        end: Alignment.bottomLeft,
                        colors: [
                          const Color(0xFFFF6B35).withValues(alpha: isDark ? 0.95 : 0.75),
                          const Color(0xFFFF6B35).withValues(alpha: 0.0),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              Positioned(
                bottom: 0,
                left: 0,
                child: IgnorePointer(
                  child: Container(
                    width: 200,
                    height: 200,
                    decoration: BoxDecoration(
                      borderRadius: const BorderRadius.only(
                        topRight: Radius.circular(200),
                      ),
                      gradient: LinearGradient(
                        begin: Alignment.bottomLeft,
                        end: Alignment.topRight,
                        colors: [
                          const Color(0xFFD946EF).withValues(alpha: isDark ? 0.85 : 0.50),
                          const Color(0xFF8B5CF6).withValues(alpha: isDark ? 0.45 : 0.22),
                          const Color(0xFFD946EF).withValues(alpha: 0.0),
                        ],
                        stops: const [0.0, 0.5, 1.0],
                      ),
                    ),
                  ),
                ),
              ),
              Positioned(
                bottom: 0,
                left: 0,
                child: IgnorePointer(
                  child: Container(
                    width: 110,
                    height: 110,
                    decoration: BoxDecoration(
                      borderRadius: const BorderRadius.only(
                        topRight: Radius.circular(110),
                      ),
                      gradient: LinearGradient(
                        begin: Alignment.bottomLeft,
                        end: Alignment.topRight,
                        colors: [
                          const Color(0xFFD946EF).withValues(alpha: isDark ? 0.95 : 0.72),
                          const Color(0xFFD946EF).withValues(alpha: 0.0),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              Positioned.fill(child: body),
              // Bottom nav
              Positioned(
                bottom: 0,
                left: 0,
                right: 0,
                child: _buildBottomNav(),
              ),
              // Floating center action button
              Positioned(
                bottom: 40,
                left: 0,
                right: 0,
                child: Center(
                  child: Container(
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      boxShadow: [
                        BoxShadow(
                          color: primaryColor.withValues(alpha: 0.4),
                          blurRadius: 20,
                          offset: const Offset(0, 5),
                        )
                      ],
                    ),
                    child: FloatingActionButton(
                      onPressed: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(builder: (_) => const CreateClassScreen()),
                        );
                      },
                      backgroundColor: primaryColor,
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(50),
                        side: const BorderSide(color: Colors.white, width: 4),
                      ),
                      child: Icon(Icons.add, size: 32, color: Colors.white),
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

  // ==================== HOME VIEW ====================
  Widget _buildHomeView(User user) {
    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance
          .collection('classes')
          .where('teacherId', isEqualTo: user.uid)
          .snapshots(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return Center(child: CircularProgressIndicator());
        }
        if (snapshot.hasError) {
          return Center(child: Text('Error: ${snapshot.error}'));
        }

        final classesDocs = snapshot.data?.docs ?? [];
        final classesList = classesDocs.map((doc) => ClassModel.fromMap(doc.data() as Map<String, dynamic>, doc.id)).toList();

        final todayArabic = _weekdayArabic[DateTime.now().weekday] ?? '';

        int todayCount = 0;
        final totalCount = classesList.length;
        
        List<Map<String, dynamic>> processedClasses = classesList.map((c) {
          final isToday = c.scheduledDays.contains(todayArabic);
          if (isToday) todayCount++;
          return {
            'id': c.id,
            'title': c.className,
            'isToday': isToday,
            'classModel': c,
          };
        }).toList();

        processedClasses.sort((a, b) {
          if (a['isToday'] == true && b['isToday'] == false) return -1;
          if (a['isToday'] == false && b['isToday'] == true) return 1;
          return 0;
        });

        return StreamBuilder<QuerySnapshot>(
          stream: FirebaseFirestore.instance
              .collection('lectures')
              .where('isActive', isEqualTo: true)
              .where('classId', whereIn: classesList.isEmpty ? ['__none__'] : classesList.map((c) => c.id).toList())
              .snapshots(),
          builder: (context, activeLectureSnap) {
            final activeLectures = activeLectureSnap.data?.docs ?? [];
            final hasActiveLecture = activeLectures.isNotEmpty;
            String activeLectureName = '';
            String activeClassId = '';
            String activeLectureId = '';
            if (hasActiveLecture) {
              activeLectureId = activeLectures.first.id;
              activeClassId = (activeLectures.first.data() as Map<String, dynamic>)['classId'];
              activeLectureName = classesList.firstWhere(
                (c) => c.id == activeClassId,
                orElse: () => classesList.first,
              ).className;
            }

            return ListView(
              padding: const EdgeInsets.only(left: 24, right: 24, top: 16, bottom: 120),
              children: [
                ProfileHeader(
                  name: 'د. $_teacherName',
                  profileImageUrl: _profileImageUrl,
                  onLogout: _logout,
                ),
                SizedBox(height: 24),
                // Active lecture live banner
                if (hasActiveLecture)
                  GestureDetector(
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => LectureQrScreen(
                            classId: activeClassId,
                            className: activeLectureName,
                            existingLectureId: activeLectureId,
                          ),
                        ),
                      );
                    },
                    child: Container(
                      margin: const EdgeInsets.only(bottom: 16),
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: Colors.green.shade600,
                        borderRadius: BorderRadius.circular(16),
                        boxShadow: [BoxShadow(color: Colors.green.withValues(alpha: 0.3), blurRadius: 12, offset: const Offset(0, 4))],
                      ),
                      child: Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.2), shape: BoxShape.circle),
                            child: Icon(Icons.radio_button_checked, color: Colors.white, size: 22),
                          ),
                          SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text('محاضرة نشطة الآن 🔴', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 15)),
                                Text(activeLectureName, style: TextStyle(color: Colors.white.withValues(alpha: 0.85), fontSize: 13)),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                HeroCard(
                  title: todayCount > 0 ? 'استعد ليوم حافل!' : 'مرحباً بك!',
                  subtitle: todayCount > 0
                      ? 'لديك $todayCount محاضرات اليوم'
                      : 'لديك $totalCount فصول دراسية إجمالاً',
                ),
                SizedBox(height: 24),
                _buildSectionHeader('الفصول'),
                SizedBox(height: 16),
                if (processedClasses.isEmpty)
                  Center(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 40),
                      child: Column(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(24),
                            decoration: BoxDecoration(color: context.ink.withValues(alpha: 0.05), shape: BoxShape.circle),
                            child: Icon(Icons.class_outlined, size: 48, color: context.muted),
                          ),
                          SizedBox(height: 16),
                          Text('لا يوجد فصول حالياً', style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold, color: context.ink)),
                          SizedBox(height: 8),
                          Text('اضغط على + لإنشاء فصل جديد', style: TextStyle(color: context.muted, fontSize: 13)),
                        ],
                      ),
                    ),
                  ),
                ...processedClasses.map((classData) {
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 16.0),
                    child: TeacherClassCard(
                      classData: classData,
                      isToday: classData['isToday'] == true,
                      onDetailsPressed: () {
                        Navigator.push(context, MaterialPageRoute(builder: (_) => ClassDetailsScreen(classModel: classData['classModel'])));
                      },
                      onDeletePressed: () {
                        _showDeleteDialog(classData['id'], classData['title']);
                      },
                      onStartLecturePressed: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => LectureQrScreen(classId: classData['id'], className: classData['title']),
                          ),
                        );
                      },
                    ),
                  );
                }),
              ],
            );
          },
        );
      },
    );
  }


  // ==================== STUDENTS VIEW ====================
  Widget _buildStudentsView(User user) {
    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance
          .collection('classes')
          .where('teacherId', isEqualTo: user.uid)
          .snapshots(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return Center(child: CircularProgressIndicator());
        }
        final classesDocs = snapshot.data?.docs ?? [];
        if (classesDocs.isEmpty) {
          return Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.group_off_rounded, size: 80, color: textSecondary.withValues(alpha: 0.3)),
                SizedBox(height: 16),
                Text(
                  'لا يوجد فصول بعد',
                  style: TextStyle(fontSize: 18, color: textSecondary, fontWeight: FontWeight.bold),
                ),
              ],
            ),
          );
        }
        final classesList = classesDocs.map((doc) => ClassModel.fromMap(doc.data() as Map<String, dynamic>, doc.id)).toList();

        return ListView(
          padding: const EdgeInsets.only(left: 24, right: 24, top: 16, bottom: 120),
          children: [
            Text('طلابي',
              style: TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.w900,
                color: Theme.of(context).brightness == Brightness.dark ? AppTheme.darkInk : context.ink,
              ),
            ),
            SizedBox(height: 16),
            ...classesList.map((cls) {
              return StreamBuilder<QuerySnapshot>(
                stream: FirebaseFirestore.instance
                    .collection('lectures')
                    .where('classId', isEqualTo: cls.id)
                    .snapshots(),
                builder: (context, lectureSnap) {
                  final lectures = lectureSnap.data?.docs.toList() ?? [];
                  
                  // Sort locally to avoid Firestore composite index requirement
                  lectures.sort((a, b) {
                    final aTime = (a.data() as Map<String, dynamic>)['startTime'] as Timestamp?;
                    final bTime = (b.data() as Map<String, dynamic>)['startTime'] as Timestamp?;
                    if (aTime == null || bTime == null) return 0;
                    return bTime.compareTo(aTime);
                  });
                  
                  // Calculate Master Roster dynamically
                  final Set<String> uniqueStudents = {};
                  for (var doc in lectures) {
                    final data = doc.data() as Map<String, dynamic>;
                    uniqueStudents.addAll(List<String>.from(data['attendedStudentIds'] ?? []));
                  }
                  
                  return Container(
                    margin: const EdgeInsets.only(bottom: 16),
                    decoration: BoxDecoration(
                      color: Theme.of(context).cardColor,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: primaryColor.withValues(alpha: 0.1)),
                      boxShadow: [
                        BoxShadow(
                          color: primaryColor.withValues(alpha: 0.05),
                          blurRadius: 10,
                          offset: const Offset(0, 4),
                        )
                      ],
                    ),
                    child: Theme(
                      data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
                      child: ExpansionTile(
                        tilePadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
                        childrenPadding: const EdgeInsets.only(left: 20, right: 20, bottom: 20),
                        iconColor: primaryColor,
                        collapsedIconColor: textSecondary,
                        title: Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(10),
                              decoration: BoxDecoration(
                                color: primaryColor.withValues(alpha: 0.1),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Icon(Icons.school_rounded, color: primaryColor),
                            ),
                            SizedBox(width: 16),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(cls.className, style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: textPrimary)),
                                  SizedBox(height: 4),
                                  Text('إجمالي المسجلين: ${uniqueStudents.length} طالب', style: TextStyle(fontSize: 13, color: textSecondary)),
                                ],
                              ),
                            ),
                          ],
                        ),
                        children: [
                          if (lectures.isEmpty)
                            Padding(
                              padding: const EdgeInsets.all(16),
                              child: Text('لم يتم تسجيل أي محاضرات بعد.', style: TextStyle(color: textSecondary)),
                            )
                          else
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Divider(color: context.ink.withValues(alpha: 0.05)),
                                SizedBox(height: 8),
                                Text('سجل المحاضرات الأخير:', style: TextStyle(fontWeight: FontWeight.bold, color: textPrimary)),
                                SizedBox(height: 12),
                                ...lectures.take(5).map((lDoc) {
                                  final lData = lDoc.data() as Map<String, dynamic>;
                                  final attendees = List<String>.from(lData['attendedStudentIds'] ?? []);
                                  final startTime = (lData['startTime'] as Timestamp?)?.toDate();
                                  final dateStr = startTime != null ? '${startTime.day}/${startTime.month}' : '';
                                  
                                  // Attendance Percentage
                                  final maxStudents = uniqueStudents.isEmpty ? 1 : uniqueStudents.length;
                                  final double percentage = (attendees.length / maxStudents).clamp(0.0, 1.0);
                                  
                                  return Padding(
                                    padding: const EdgeInsets.only(bottom: 12),
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Row(
                                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                          children: [
                                            Text('محاضرة $dateStr', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: textPrimary)),
                                            Text('${attendees.length} / ${uniqueStudents.length} حاضر', style: TextStyle(fontSize: 13, color: textSecondary, fontWeight: FontWeight.w500)),
                                          ],
                                        ),
                                        SizedBox(height: 6),
                                        ClipRRect(
                                          borderRadius: BorderRadius.circular(4),
                                          child: LinearProgressIndicator(
                                            value: percentage,
                                            minHeight: 8,
                                            backgroundColor: context.ink.withValues(alpha: 0.05),
                                            color: percentage >= 0.75 ? Colors.green : (percentage >= 0.5 ? Colors.orange : Colors.red),
                                          ),
                                        ),
                                      ],
                                    ),
                                  );
                                }),
                              ],
                            ),
                        ],
                      ),
                    ),
                  );
                },
              );
            }),
          ],
        );
      },
    );
  }

  // ==================== REPORTS VIEW ====================
  Widget _buildReportsView(User user) {
    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance
          .collection('classes')
          .where('teacherId', isEqualTo: user.uid)
          .snapshots(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return Center(child: CircularProgressIndicator());
        }
        final classesDocs = snapshot.data?.docs ?? [];
        final classesList = classesDocs.map((doc) => ClassModel.fromMap(doc.data() as Map<String, dynamic>, doc.id)).toList();

        return ListView(
          padding: const EdgeInsets.only(left: 24, right: 24, top: 16, bottom: 120),
          children: [
            Text('التقارير',
              style: TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.w900,
                color: Theme.of(context).brightness == Brightness.dark ? AppTheme.darkInk : context.ink,
              ),
            ),
            SizedBox(height: 16),
            // Summary card
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: Theme.of(context).cardColor,
                borderRadius: BorderRadius.circular(16),
                boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.02), blurRadius: 4, offset: const Offset(0, 2))],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(Icons.school, color: primaryColor, size: 28),
                      SizedBox(width: 8),
                      Text('إجمالي الفصول: ${classesList.length}', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                    ],
                  ),
                ],
              ),
            ),
            SizedBox(height: 16),
            // Per-class reports
            ...classesList.map((cls) {
              return StreamBuilder<QuerySnapshot>(
                stream: FirebaseFirestore.instance
                    .collection('lectures')
                    .where('classId', isEqualTo: cls.id)
                    .snapshots(),
                builder: (context, lectureSnap) {
                  final totalLectures = lectureSnap.data?.docs.length ?? 0;
                  int totalAttendees = 0;
                  final Set<String> uniqueStudents = {};
                  
                  for (var doc in lectureSnap.data?.docs ?? []) {
                    final data = doc.data() as Map<String, dynamic>;
                    final attendedList = List<String>.from(data['attendedStudentIds'] ?? []);
                    totalAttendees += attendedList.length;
                    uniqueStudents.addAll(attendedList);
                  }
                  
                  final maxPossibleAttendance = totalLectures * uniqueStudents.length;
                  final avgAttendance = maxPossibleAttendance > 0 
                      ? '${((totalAttendees / maxPossibleAttendance) * 100).toStringAsFixed(1)}%' 
                      : '0%';

                  return Container(
                    margin: const EdgeInsets.only(bottom: 12),
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Theme.of(context).cardColor,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: context.ink.withValues(alpha: 0.1)),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(cls.className, style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: textPrimary)),
                        SizedBox(height: 8),
                        Row(
                          children: [
                            _buildMiniStat('المحاضرات', '$totalLectures', Icons.play_circle_outline),
                            SizedBox(width: 16),
                            _buildMiniStat('متوسط الحضور', avgAttendance, Icons.people_outline),
                          ],
                        ),
                      ],
                    ),
                  );
                },
              );
            }) ,
          ],
        );
      },
    );
  }

  Widget _buildMiniStat(String label, String value, IconData icon) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: backgroundColor,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          children: [
            Icon(icon, color: primaryColor, size: 20),
            SizedBox(width: 8),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(value, style: TextStyle(fontWeight: FontWeight.bold, color: textPrimary)),
                Text(label, style: TextStyle(fontSize: 10, color: textSecondary)),
              ],
            ),
          ],
        ),
      ),
    );
  }

  // ==================== SETTINGS VIEW ====================
  Widget _buildSettingsView(User user) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final primaryColor = Theme.of(context).colorScheme.primary;
    final textPrimary = isDark ? AppTheme.darkInk : context.ink;
    final textSecondary = isDark ? AppTheme.darkMuted : context.muted;
    return ListView(
      padding: const EdgeInsets.only(left: 24, right: 24, top: 16, bottom: 120),
      children: [
        Text('الإعدادات', style: TextStyle(fontSize: 24, fontWeight: FontWeight.w900, color: textPrimary)),
        SizedBox(height: 24),
        Container(
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: isDark ? AppTheme.darkSurface : Colors.white,
            borderRadius: BorderRadius.circular(20),
            border: isDark ? Border.all(color: const Color(0xFF2A3853), width: 1) : null,
            boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: isDark ? 0.18 : 0.05), blurRadius: 12, offset: const Offset(0, 4))],
          ),
          child: Column(
            children: [
              GestureDetector(
                onTap: _isUploadingProfilePic ? null : _uploadProfilePicture,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    CircleAvatar(
                      radius: 40,
                      backgroundColor: primaryColor.withValues(alpha: 0.1),
                      backgroundImage: _profileImageUrl != null ? NetworkImage(_profileImageUrl!) : null,
                      child: _profileImageUrl == null
                          ? Icon(Icons.person, size: 48, color: primaryColor)
                          : null,
                    ),
                    if (_isUploadingProfilePic)
                      const CircularProgressIndicator(color: Colors.white),
                    Positioned(
                      bottom: 0,
                      right: 0,
                      child: Container(
                        padding: const EdgeInsets.all(4),
                        decoration: BoxDecoration(
                          color: primaryColor,
                          shape: BoxShape.circle,
                          border: Border.all(color: Colors.white, width: 2),
                        ),
                        child: Icon(Icons.camera_alt, color: Colors.white, size: 16),
                      ),
                    ),
                  ],
                ),
              ),
              SizedBox(height: 16),
              Text(
                _teacherName,
                style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
              ),
              SizedBox(height: 8),
              Text(
                user.email ?? '',
                style: TextStyle(fontSize: 14, color: textSecondary, fontWeight: FontWeight.w500),
              ),
              SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: isDark ? primaryColor.withValues(alpha: 0.25) : Colors.blue.shade50,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text('معلم', style: TextStyle(color: isDark ? const Color(0xFF93C5FD) : primaryColor, fontWeight: FontWeight.bold)),
              ),
              SizedBox(height: 12),
              SwitchListTile.adaptive(
                contentPadding: EdgeInsets.zero,
                title: Text(
                  'الوضع الليلي',
                  style: TextStyle(fontWeight: FontWeight.w800, color: textPrimary),
                ),
                subtitle: Text(
                  'بدّل بين الواجهة الفاتحة والداكنة',
                  style: TextStyle(color: textSecondary, fontSize: 13),
                ),
                value: Theme.of(context).brightness == Brightness.dark,
                onChanged: (_) => AppThemeController.toggle(),
              ),
            ],
          ),
        ),
        SizedBox(height: 24),
        SizedBox(
          width: double.infinity,
          height: 50,
          child: ElevatedButton.icon(
            onPressed: _logout,
            icon: Icon(Icons.logout),
            label: Text('تسجيل الخروج', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red.shade50,
              foregroundColor: Colors.red.shade700,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              elevation: 0,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildSectionHeader(String title) {
    return Text(
      title,
      style: TextStyle(
        fontSize: 20,
        fontWeight: FontWeight.bold,
        color: textPrimary,
        letterSpacing: -0.5,
      ),
    );
  }

  void _showDeleteDialog(String classId, String className) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('حذف الفصل'),
        content: Text('هل أنت متأكد من حذف "$className"؟'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: Text('إلغاء')),
          TextButton(
            onPressed: () async {
              Navigator.pop(ctx);
              await FirebaseFirestore.instance.collection('classes').doc(classId).delete();
              if (mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text('تم حذف "$className"'), backgroundColor: Colors.orange),
                );
              }
            },
            child: Text('حذف', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
  }

  Widget _buildBottomNav() {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      height: 80,
      decoration: BoxDecoration(
        color: isDark
            ? const Color(0xFF121A2B).withValues(alpha: 0.97)
            : Colors.white.withValues(alpha: 0.97),
        border: Border(
          top: BorderSide(
            color: isDark ? const Color(0xFF27314A) : const Color(0xFFEEF2F8),
          ),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? 0.32 : 0.07),
            blurRadius: 24,
            offset: const Offset(0, -4),
          ),
        ],
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          _buildNavItem(Icons.home_rounded, Icons.home_outlined, 'الرئيسية', 0),
          _buildNavItem(Icons.people_rounded, Icons.people_outline, 'طلابي', 1),
          SizedBox(width: 60),
          _buildNavItem(Icons.bar_chart_rounded, Icons.bar_chart_outlined, 'التقارير', 2),
          _buildNavItem(Icons.settings_rounded, Icons.settings_outlined, 'الإعدادات', 3),
        ],
      ),
    );
  }

  Widget _buildNavItem(IconData activeIcon, IconData inactiveIcon, String label, int index) {
    final isSelected = _selectedIndex == index;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final unselected = isDark ? AppTheme.darkMuted : const Color(0xFFADB5C7);
    return GestureDetector(
      onTap: () => setState(() => _selectedIndex = index),
      behavior: HitTestBehavior.opaque,
      child: SizedBox(
        width: 72,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          mainAxisSize: MainAxisSize.min,
          children: [
            AnimatedContainer(
              duration: const Duration(milliseconds: 260),
              curve: Curves.easeOutCubic,
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: isSelected
                    ? primaryColor.withValues(alpha: isDark ? 0.18 : 0.12)
                    : Colors.transparent,
                borderRadius: BorderRadius.circular(20),
              ),
              child: Icon(
                isSelected ? activeIcon : inactiveIcon,
                color: isSelected ? primaryColor : unselected,
                size: 22,
              ),
            ),
            SizedBox(height: 2),
            FittedBox(
              fit: BoxFit.scaleDown,
              child: AnimatedDefaultTextStyle(
                duration: const Duration(milliseconds: 200),
                style: TextStyle(
                  fontSize: 10,
                  fontWeight: isSelected ? FontWeight.w800 : FontWeight.w500,
                  color: isSelected ? primaryColor : unselected,
                ),
                child: Text(label, maxLines: 1, overflow: TextOverflow.ellipsis),
              ),
            ),
          ],
        ),
      ),
    );
  }
}




