import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:mobile/student/scan_qr_screen.dart';
import '../auth/login_screen.dart';
import 'package:image_picker/image_picker.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'dart:io';
import '../components/profile_header.dart';
import '../theme/app_theme.dart';
class StudentDashboard extends StatefulWidget {
  const StudentDashboard({super.key});

  @override
  State<StudentDashboard> createState() => _StudentDashboardState();
}

class _StudentDashboardState extends State<StudentDashboard> {
  int _selectedIndex = 0;

  final Color primaryColor = AppTheme.primary;
  final Color backgroundColor = AppTheme.canvas;

  String _studentName = '...';
  String? _profileImageUrl;
  bool _isUploadingProfilePic = false;
  final Map<String, Future<DocumentSnapshot>> _classDocFutures = {};

  Future<DocumentSnapshot> _classDocFuture(String classId) {
    return _classDocFutures.putIfAbsent(
      classId,
      () => FirebaseFirestore.instance.collection('classes').doc(classId).get(),
    );
  }

  @override
  void initState() {
    super.initState();
    _fetchStudentName();
  }

  Future<void> _fetchStudentName() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user != null) {
      final doc = await FirebaseFirestore.instance.collection('users').doc(user.uid).get();
      if (doc.exists && mounted) {
        setState(() {
          _studentName = doc.data()!['name'] ?? 'طالب';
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

  String _getGreeting() {
    final hour = DateTime.now().hour;
    if (hour >= 5 && hour < 12) return 'صباح الخير ☀️';
    if (hour >= 12 && hour < 17) return 'مساء الخير 🌤️';
    return 'مساء النور 🌙';
  }

  @override
  Widget build(BuildContext context) {
    Widget body;
    switch (_selectedIndex) {
      case 0:
        body = _buildHomeView();
        break;
      case 1:
        body = _buildScheduleView();
        break;
      case 2:
        body = _buildReportsView();
        break;
      case 3:
        body = _buildProfileView();
        break;
      default:
        body = _buildHomeView();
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
              // ═══ TOP-RIGHT outer quarter-circle ═══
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
              // ═══ BOTTOM-LEFT outer quarter-circle ═══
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
              Positioned.fill(
                child: body,
              ),
              // Custom Bottom Navigation Bar
              Positioned(
                bottom: 0,
                left: 0,
                right: 0,
                child: _buildBottomNav(),
              ),
              // Floating Center Action Button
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
                          blurRadius: 15,
                          offset: const Offset(0, 8),
                        )
                      ]
                    ),
                    child: FloatingActionButton(
                      onPressed: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(builder: (_) => const ScanQrScreen()),
                        );
                      },
                      backgroundColor: primaryColor,
                      elevation: 0,
                      shape: const CircleBorder(),
                      child: Icon(Icons.qr_code_scanner, size: 32, color: Colors.white),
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
  Widget _buildHomeView() {
    return ListView(
      padding: const EdgeInsets.only(bottom: 100),
      children: [
        ProfileHeader(
          name: _studentName,
          profileImageUrl: _profileImageUrl,
          onLogout: _logout,
          greeting: _getGreeting(),
        ),
        _buildQrHeroCard(),
        _buildStatsSection(),
        _buildRecentClassesSection(),
      ],
    );
  }

  // ==================== SCHEDULE VIEW ====================
  Widget _buildScheduleView() {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return Center(child: Text('غير مسجل'));

    return ListView(
      padding: const EdgeInsets.only(bottom: 100, top: 16, left: 16, right: 16),
      children: [
        Row(
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: AppTheme.primary.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Icon(Icons.calendar_month_rounded, color: AppTheme.primary, size: 22),
            ),
            SizedBox(width: 12),
            Text(
              'سجل حضوري',
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.w900,
                color: Theme.of(context).brightness == Brightness.dark ? AppTheme.darkInk : context.ink,
              ),
            ),
          ],
        ),
        SizedBox(height: 6),
        Text(
          'تتبع جميع المحاضرات التي سجلت حضورك فيها',
          style: TextStyle(fontSize: 14, color: Theme.of(context).brightness == Brightness.dark ? AppTheme.darkMuted : context.muted),
        ),
        SizedBox(height: 24),
        StreamBuilder<QuerySnapshot>(
          stream: FirebaseFirestore.instance
              .collection('lectures')
              .where('attendedStudentIds', arrayContains: user.uid)
              .snapshots(),
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return Center(child: Padding(padding: EdgeInsets.all(32), child: CircularProgressIndicator()));
            }
            if (snapshot.hasError) {
              return Center(child: Text('خطأ: ${snapshot.error}'));
            }
            final docs = snapshot.data?.docs ?? [];
            docs.sort((a, b) {
              final aTime = (a.data() as Map<String, dynamic>)['startTime'] as Timestamp?;
              final bTime = (b.data() as Map<String, dynamic>)['startTime'] as Timestamp?;
              if (aTime == null || bTime == null) return 0;
              return bTime.compareTo(aTime);
            });
            if (docs.isEmpty) {
              return _buildEmptyState(
                icon: Icons.history_rounded,
                title: 'لا يوجد سجل حضور',
                subtitle: 'لم تقم بتسجيل حضور في أي محاضرة حتى الآن.',
              );
            }

            final isDark = Theme.of(context).brightness == Brightness.dark;

            return Stack(
              children: [
                // The vertical timeline line (positioned on the right in RTL)
                Positioned(
                  right: 21,
                  top: 20,
                  bottom: 20,
                  child: Container(
                    width: 2,
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          AppTheme.primary,
                          AppTheme.primary.withValues(alpha: 0.1),
                        ],
                      ),
                    ),
                  ),
                ),
                Column(
                  children: List.generate(docs.length, (index) {
                    final doc = docs[index];
                    final data = doc.data() as Map<String, dynamic>;
                    final startTime = (data['startTime'] as Timestamp?)?.toDate();
                    final classId = data['classId'] ?? '';
                    final isActive = data['isActive'] ?? false;
                    
                    final String timeString = startTime != null 
                        ? '${startTime.hour > 12 ? startTime.hour - 12 : (startTime.hour == 0 ? 12 : startTime.hour)}:${startTime.minute.toString().padLeft(2, '0')} ${startTime.hour >= 12 ? 'م' : 'ص'}'
                        : '--:--';
                    
                    final String dateString = startTime != null
                        ? '${startTime.day}/${startTime.month}/${startTime.year}'
                        : 'تاريخ غير معروف';

                    return FutureBuilder<DocumentSnapshot>(
                      future: _classDocFuture(classId),
                      builder: (context, classSnap) {
                        final className = classSnap.data?.exists == true
                            ? (classSnap.data!.data() as Map<String, dynamic>)['className'] ?? 'مادة غير معروفة'
                            : 'مادة غير معروفة';
                        
                        final cardColor = isDark ? AppTheme.darkSurface : Colors.white;
                        final borderCol = isDark ? const Color(0xFF27314A) : const Color(0xFFEEF2F8);
                        final textPrimary = isDark ? AppTheme.darkInk : context.ink;
                        final textSecondary = isDark ? AppTheme.darkMuted : context.muted;
                        
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 20.0),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              // Timeline Node
                              Container(
                                margin: const EdgeInsets.only(top: 18),
                                width: 44,
                                height: 44,
                                decoration: BoxDecoration(
                                  color: isDark ? const Color(0xFF0C0A1A) : AppTheme.canvas,
                                  shape: BoxShape.circle,
                                ),
                                child: Center(
                                  child: Container(
                                    width: 16,
                                    height: 16,
                                    decoration: BoxDecoration(
                                      color: isActive ? AppTheme.mint : AppTheme.primary,
                                      shape: BoxShape.circle,
                                      border: Border.all(
                                        color: isActive ? AppTheme.mint.withValues(alpha: 0.3) : AppTheme.primary.withValues(alpha: 0.3),
                                        width: 4,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                              SizedBox(width: 12),
                              // Lecture Card
                              Expanded(
                                child: Container(
                                  decoration: BoxDecoration(
                                    color: cardColor,
                                    borderRadius: BorderRadius.circular(20),
                                    border: Border.all(color: borderCol),
                                    boxShadow: [
                                      BoxShadow(
                                        color: Colors.black.withValues(alpha: isDark ? 0.15 : 0.03),
                                        blurRadius: 10,
                                        offset: const Offset(0, 4),
                                      )
                                    ],
                                  ),
                                  child: Padding(
                                    padding: const EdgeInsets.all(16),
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Row(
                                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                          children: [
                                            Expanded(
                                              child: Text(
                                                className,
                                                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 17, color: textPrimary),
                                                overflow: TextOverflow.ellipsis,
                                              ),
                                            ),
                                            if (isActive)
                                              Container(
                                                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                                decoration: BoxDecoration(
                                                  color: AppTheme.mint.withValues(alpha: 0.1),
                                                  borderRadius: BorderRadius.circular(12),
                                                ),
                                                child: Row(
                                                  mainAxisSize: MainAxisSize.min,
                                                  children: [
                                                    Container(
                                                      width: 6, height: 6,
                                                      decoration: BoxDecoration(color: AppTheme.mint, shape: BoxShape.circle),
                                                    ),
                                                    SizedBox(width: 4),
                                                    Text('مستمرة الآن', style: TextStyle(color: AppTheme.mint, fontSize: 11, fontWeight: FontWeight.bold)),
                                                  ],
                                                ),
                                              ),
                                          ],
                                        ),
                                        SizedBox(height: 12),
                                        Row(
                                          children: [
                                            Icon(Icons.calendar_today_rounded, size: 16, color: textSecondary),
                                            SizedBox(width: 6),
                                            Text(dateString, style: TextStyle(color: textSecondary, fontSize: 13, fontWeight: FontWeight.w500)),
                                            SizedBox(width: 16),
                                            Icon(Icons.access_time_rounded, size: 16, color: textSecondary),
                                            SizedBox(width: 6),
                                            Text(timeString, style: TextStyle(color: textSecondary, fontSize: 13, fontWeight: FontWeight.w500)),
                                          ],
                                        ),
                                        SizedBox(height: 12),
                                        Container(
                                          width: double.infinity,
                                          padding: const EdgeInsets.symmetric(vertical: 8),
                                          decoration: BoxDecoration(
                                            color: isDark ? AppTheme.primary.withValues(alpha: 0.15) : AppTheme.primary.withValues(alpha: 0.05),
                                            borderRadius: BorderRadius.circular(10),
                                          ),
                                          child: Center(
                                            child: Text(
                                              'تم تسجيل الحضور',
                                              style: TextStyle(
                                                color: isDark ? const Color(0xFF93C5FD) : AppTheme.primary,
                                                fontSize: 13,
                                                fontWeight: FontWeight.bold,
                                              ),
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        );
                      },
                    );
                  }),
                ),
              ],
            );
          },
        ),
      ],
    );
  }

  // ==================== REPORTS VIEW ====================
  Widget _buildReportsView() {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return Center(child: Text('غير مسجل'));

    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance
          .collection('lectures')
          .where('attendedStudentIds', arrayContains: user.uid)
          .snapshots(),
      builder: (context, attendedSnap) {
        if (attendedSnap.connectionState == ConnectionState.waiting) {
          return Center(child: CircularProgressIndicator());
        }

        final attendedDocs = attendedSnap.data?.docs ?? [];
        if (attendedDocs.isEmpty) {
          return _buildEmptyState(
            icon: Icons.bar_chart_outlined,
            title: 'لا توجد تقارير بعد',
            subtitle: 'سيظهر تقرير حضورك هنا بعد مسح أول QR',
          );
        }

        // Group attended lectures by classId
        final Map<String, int> attendedPerClass = {};
        for (final doc in attendedDocs) {
          final classId = (doc.data() as Map<String, dynamic>)['classId'] as String? ?? '';
          if (classId.isNotEmpty) {
            attendedPerClass[classId] = (attendedPerClass[classId] ?? 0) + 1;
          }
        }

        final classIds = attendedPerClass.keys.toList();
        final totalAttended = attendedDocs.length;

        return StreamBuilder<QuerySnapshot>(
          stream: FirebaseFirestore.instance
              .collection('lectures')
              .snapshots(),
          builder: (context, allLecturesSnap) {
            // Count total lectures per class
            final Map<String, int> totalPerClass = {};
            for (final doc in allLecturesSnap.data?.docs ?? []) {
              final data = doc.data() as Map<String, dynamic>;
              final classId = data['classId'] as String? ?? '';
              if (attendedPerClass.containsKey(classId)) {
                totalPerClass[classId] = (totalPerClass[classId] ?? 0) + 1;
              }
            }

            final totalAll = totalPerClass.values.fold(0, (a, b) => a + b);
            final overallPct = totalAll > 0 ? ((totalAttended / totalAll) * 100).round() : 0;
            final hasWarning = overallPct < 75 && totalAll > 0;

            return ListView(
              padding: const EdgeInsets.only(bottom: 100, top: 16, left: 16, right: 16),
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: AppTheme.primary.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Icon(Icons.bar_chart_rounded, color: AppTheme.primary, size: 22),
                    ),
                    SizedBox(width: 12),
                    Text(
                      'تقرير الحضور',
                      style: TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w900,
                        color: Theme.of(context).brightness == Brightness.dark ? AppTheme.darkInk : context.ink,
                      ),
                    ),
                  ],
                ),
                SizedBox(height: 16),

                // Warning banner
                if (hasWarning)
                  Container(
                    margin: const EdgeInsets.only(bottom: 16),
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: Colors.orange.shade50,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: Colors.orange.shade300),
                    ),
                    child: Row(
                      children: [
                        Icon(Icons.warning_amber_rounded, color: Colors.orange.shade700, size: 22),
                        SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            'نسبة حضورك الإجمالية $overallPct% — تحت الحد المطلوب 75%',
                            style: TextStyle(color: Colors.orange.shade800, fontWeight: FontWeight.w600, fontSize: 13),
                          ),
                        ),
                      ],
                    ),
                  ),

                // Overall summary card
                Container(
                  margin: const EdgeInsets.only(bottom: 16),
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [primaryColor, primaryColor.withValues(alpha: 0.75)],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.circular(18),
                    boxShadow: [BoxShadow(color: primaryColor.withValues(alpha: 0.3), blurRadius: 12, offset: const Offset(0, 4))],
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceAround,
                    children: [
                      _SummaryPill(label: 'محاضرات حضرتها', value: '$totalAttended'),
                      Container(width: 1, height: 40, color: Colors.white.withValues(alpha: 0.3)),
                      _SummaryPill(label: 'إجمالي المحاضرات', value: '$totalAll'),
                      Container(width: 1, height: 40, color: Colors.white.withValues(alpha: 0.3)),
                      _SummaryPill(label: 'نسبة الحضور', value: '$overallPct%'),
                    ],
                  ),
                ),

                // Per-class breakdown
                Text(
                  'تفصيل حسب المادة',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    color: Theme.of(context).brightness == Brightness.dark ? AppTheme.darkInk : context.ink,
                  ),
                ),
                SizedBox(height: 12),

                ...classIds.map((classId) {
                  final attended = attendedPerClass[classId] ?? 0;
                  final total = totalPerClass[classId] ?? 0;
                  final pct = total > 0 ? ((attended / total) * 100).round() : 0;

                  Color barColor = AppTheme.mint;
                  Color bgColor = AppTheme.mint.withValues(alpha: 0.1);
                  if (pct < 75) { barColor = AppTheme.amber; bgColor = AppTheme.amber.withValues(alpha: 0.1); }
                  if (pct < 50) { barColor = AppTheme.danger; bgColor = AppTheme.danger.withValues(alpha: 0.1); }

                  return FutureBuilder<DocumentSnapshot>(
                    future: _classDocFuture(classId),
                    builder: (context, classSnap) {
                      final className = classSnap.data?.exists == true
                          ? (classSnap.data!.data() as Map<String, dynamic>)['className'] ?? 'مادة'
                          : 'مادة';

                      final isDark = Theme.of(context).brightness == Brightness.dark;
                      final cardColor = isDark ? AppTheme.darkSurface : Colors.white;
                      final borderCol = isDark ? const Color(0xFF27314A) : const Color(0xFFEEF2F8);
                      final textPrimary = isDark ? AppTheme.darkInk : context.ink;
                      final textSecondary = isDark ? AppTheme.darkMuted : context.muted;
                      return Container(
                        margin: const EdgeInsets.only(bottom: 12),
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: cardColor,
                          borderRadius: BorderRadius.circular(18),
                          border: Border.all(color: borderCol),
                          boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: isDark ? 0.18 : 0.04), blurRadius: 10, offset: const Offset(0, 4))],
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  child: Text(className, style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: textPrimary)),
                                ),
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                                  decoration: BoxDecoration(
                                    color: bgColor,
                                    borderRadius: BorderRadius.circular(20),
                                    border: Border.all(color: barColor.withValues(alpha: 0.25)),
                                  ),
                                  child: Text('$pct%', style: TextStyle(color: barColor, fontWeight: FontWeight.w900, fontSize: 13)),
                                ),
                              ],
                            ),
                            SizedBox(height: 12),
                            ClipRRect(
                              borderRadius: BorderRadius.circular(8),
                              child: LinearProgressIndicator(
                                value: total > 0 ? attended / total : 0,
                                minHeight: 10,
                                backgroundColor: isDark ? const Color(0xFF27314A) : const Color(0xFFEEF2F8),
                                valueColor: AlwaysStoppedAnimation<Color>(barColor),
                              ),
                            ),
                            SizedBox(height: 8),
                            Text('$attended من $total محاضرة', style: TextStyle(fontSize: 12, color: textSecondary, fontWeight: FontWeight.w600)),
                          ],
                        ),
                      );
                    },
                  );
                }),
              ],
            );
          },
        );
      },
    );
  }

  Widget _buildEmptyState({required IconData icon, required String title, required String subtitle}) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(40),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(28),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [AppTheme.primary.withValues(alpha: isDark ? 0.18 : 0.08), AppTheme.primary.withValues(alpha: isDark ? 0.10 : 0.04)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                shape: BoxShape.circle,
                border: Border.all(color: AppTheme.primary.withValues(alpha: 0.15)),
              ),
              child: Icon(icon, size: 48, color: AppTheme.primary.withValues(alpha: 0.7)),
            ),
            SizedBox(height: 20),
            Text(title, style: TextStyle(fontSize: 17, fontWeight: FontWeight.w900, color: isDark ? AppTheme.darkInk : context.ink)),
            SizedBox(height: 8),
            Text(subtitle, style: TextStyle(fontSize: 13, color: isDark ? AppTheme.darkMuted : context.muted, height: 1.5), textAlign: TextAlign.center),
          ],
        ),
      ),
    );
  }

  // ==================== PROFILE VIEW ====================
  Widget _buildProfileView() {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final primaryColor = Theme.of(context).colorScheme.primary;
    final textPrimary = isDark ? AppTheme.darkInk : context.ink;
    final textSecondary = isDark ? AppTheme.darkMuted : context.muted;
    final user = FirebaseAuth.instance.currentUser;
    return ListView(
      padding: const EdgeInsets.only(bottom: 100, top: 16, left: 16, right: 16),
      children: [
        Row(
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: AppTheme.primary.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Icon(Icons.person_rounded, color: AppTheme.primary, size: 22),
            ),
            SizedBox(width: 12),
            Text(
              'حسابي',
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.w900,
                color: Theme.of(context).brightness == Brightness.dark ? AppTheme.darkInk : context.ink,
              ),
            ),
          ],
        ),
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
                _studentName,
                style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
              ),
              SizedBox(height: 8),
              Text(
                user?.email ?? '',
                style: TextStyle(fontSize: 14, color: textSecondary, fontWeight: FontWeight.w500),
              ),
              SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: isDark ? primaryColor.withValues(alpha: 0.25) : Colors.blue.shade50,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text('طالب', style: TextStyle(color: isDark ? const Color(0xFF93C5FD) : primaryColor, fontWeight: FontWeight.bold)),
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



  Widget _buildQrHeroCard() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 24, 16, 16),
      child: Container(
        decoration: BoxDecoration(
          color: primaryColor,
          borderRadius: BorderRadius.circular(24),
          boxShadow: [
            BoxShadow(
              color: primaryColor.withValues(alpha: 0.3),
              blurRadius: 20,
              offset: const Offset(0, 10),
            ),
          ],
        ),
        clipBehavior: Clip.antiAlias,
        child: Stack(
          children: [
            Positioned(
              top: -40,
              right: -40,
              child: Container(
                width: 160,
                height: 160,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: Colors.white.withValues(alpha: 0.1),
                ),
              ),
            ),
            Positioned(
              bottom: -40,
              left: -40,
              child: Container(
                width: 120,
                height: 120,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: Colors.white.withValues(alpha: 0.05),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(24.0),
              child: Column(
                children: [
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.2),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(Icons.qr_code_scanner, color: Colors.white, size: 48),
                  ),
                  SizedBox(height: 16),
                  Text(
                    'تسجيل الحضور',
                    style: TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold),
                  ),
                  SizedBox(height: 4),
                  Text(
                    'امسح رمز QR الخاص بالمحاضرة الآن',
                    style: TextStyle(color: Colors.white.withValues(alpha: 0.8), fontSize: 14),
                  ),
                  SizedBox(height: 24),
                  ElevatedButton.icon(
                    onPressed: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(builder: (_) => const ScanQrScreen()),
                      );
                    },
                    icon: Icon(Icons.camera_alt, color: primaryColor, size: 20),
                    label: Text('مسح رمز QR', style: TextStyle(color: primaryColor, fontWeight: FontWeight.bold)),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.white,
                      foregroundColor: primaryColor,
                      padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 14),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      elevation: 0,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStatsSection() {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return SizedBox();

    return Padding(
      padding: const EdgeInsets.all(16.0),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'الإحصائيات',
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.w900),
              ),
              TextButton(
                onPressed: () {
                  setState(() => _selectedIndex = 2); // Go to reports
                },
                child: Text('التفاصيل', style: TextStyle(color: primaryColor, fontWeight: FontWeight.bold)),
              ),
            ],
          ),
          StreamBuilder<QuerySnapshot>(
            stream: FirebaseFirestore.instance
                .collection('lectures')
                .where('attendedStudentIds', arrayContains: user.uid)
                .snapshots(),
            builder: (context, snapshot) {
              final totalAttended = snapshot.data?.docs.length ?? 0;
              // Simple percentage approximation
              final percentage = totalAttended > 0 ? (totalAttended * 100 / (totalAttended + 2)).clamp(0, 100).toInt() : 0;
              final progressValue = percentage / 100;

              final isDark = Theme.of(context).brightness == Brightness.dark;
              return Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: isDark ? AppTheme.darkSurface : Colors.white,
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(color: isDark ? const Color(0xFF27314A) : const Color(0xFFEEF2F8)),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: isDark ? 0.18 : 0.04),
                      blurRadius: 12,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('محاضرات حضرتها', style: TextStyle(color: isDark ? AppTheme.darkMuted : context.muted, fontWeight: FontWeight.w600)),
                        SizedBox(height: 8),
                        Text('$totalAttended', style: TextStyle(fontSize: 32, fontWeight: FontWeight.w900, color: isDark ? AppTheme.darkInk : context.ink)),
                        SizedBox(height: 8),
                        Row(
                          children: [
                            Icon(Icons.check_circle_rounded, color: AppTheme.mint, size: 16),
                            SizedBox(width: 4),
                            Text('نسبة حضورك $percentage%', style: TextStyle(color: AppTheme.mint, fontSize: 12, fontWeight: FontWeight.bold)),
                          ],
                        ),
                      ],
                    ),
                    Stack(
                      alignment: Alignment.center,
                      children: [
                        SizedBox(
                          width: 90,
                          height: 90,
                          child: CircularProgressIndicator(
                            value: progressValue,
                            strokeWidth: 8,
                            backgroundColor: Colors.grey.shade100,
                            valueColor: AlwaysStoppedAnimation<Color>(primaryColor),
                            strokeCap: StrokeCap.round,
                          ),
                        ),
                        Icon(Icons.school, size: 36, color: primaryColor),
                      ],
                    ),
                  ],
                ),
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildRecentClassesSection() {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return SizedBox();

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16.0),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'المحاضرات الأخيرة',
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.w900),
              ),
              TextButton(
                onPressed: () {
                  setState(() => _selectedIndex = 1); // Go to schedule
                },
                child: Text('عرض الكل', style: TextStyle(color: primaryColor, fontWeight: FontWeight.w500)),
              ),
            ],
          ),
          SizedBox(height: 8),
          StreamBuilder<QuerySnapshot>(
            stream: FirebaseFirestore.instance
                .collection('lectures')
                .where('attendedStudentIds', arrayContains: user.uid)
                .snapshots(),
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return Center(child: Padding(padding: EdgeInsets.all(16), child: CircularProgressIndicator()));
              }
              if (snapshot.hasError) {
                return Padding(
                  padding: const EdgeInsets.all(16),
                  child: Text('خطأ: ${snapshot.error}', style: TextStyle(color: Colors.red)),
                );
              }
              final docs = snapshot.data?.docs ?? [];
              docs.sort((a, b) {
                final aTime = (a.data() as Map<String, dynamic>)['startTime'] as Timestamp?;
                final bTime = (b.data() as Map<String, dynamic>)['startTime'] as Timestamp?;
                if (aTime == null || bTime == null) return 0;
                return bTime.compareTo(aTime);
              });
              if (docs.isEmpty) {
                return Padding(
                  padding: EdgeInsets.all(16.0),
                  child: Text('لم تحضر أي محاضرة بعد. امسح رمز QR لتسجيل حضورك!', style: TextStyle(color: Colors.grey)),
                );
              }

              return Column(
                children: docs.map((doc) {
                  final data = doc.data() as Map<String, dynamic>;
                  final startTime = (data['startTime'] as Timestamp?)?.toDate();
                  final classId = data['classId'] ?? '';

                  return FutureBuilder<DocumentSnapshot>(
                    future: _classDocFuture(classId),
                    builder: (context, classSnap) {
                      final className = classSnap.data?.exists == true
                          ? (classSnap.data!.data() as Map<String, dynamic>)['className'] ?? 'مادة'
                          : 'مادة';

                      String timeText = '';
                      if (startTime != null) {
                        final now = DateTime.now();
                        final diff = now.difference(startTime);
                        if (diff.inDays == 0) {
                          timeText = 'اليوم • ${startTime.hour}:${startTime.minute.toString().padLeft(2, '0')}';
                        } else if (diff.inDays == 1) {
                          timeText = 'أمس • ${startTime.hour}:${startTime.minute.toString().padLeft(2, '0')}';
                        } else {
                          timeText = '${startTime.day}/${startTime.month} • ${startTime.hour}:${startTime.minute.toString().padLeft(2, '0')}';
                        }
                      }

                      final isDark = Theme.of(context).brightness == Brightness.dark;
                      final cardColor = isDark ? AppTheme.darkSurface : Colors.white;
                      final borderCol = isDark ? const Color(0xFF27314A) : const Color(0xFFEEF2F8);
                      final textPrimary = isDark ? AppTheme.darkInk : context.ink;
                      final textSecondary = isDark ? AppTheme.darkMuted : context.muted;
                      return Container(
                        margin: const EdgeInsets.only(bottom: 12),
                        decoration: BoxDecoration(
                          color: cardColor,
                          borderRadius: BorderRadius.circular(18),
                          border: Border.all(color: borderCol),
                          boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: isDark ? 0.18 : 0.04), blurRadius: 10, offset: const Offset(0, 4))],
                        ),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(18),
                          child: IntrinsicHeight(
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                Container(
                                  width: 4,
                                  decoration: const BoxDecoration(
                                    gradient: AppGradients.hero,
                                  ),
                                ),
                                Expanded(
                                  child: Padding(
                                    padding: const EdgeInsets.all(14),
                                    child: Row(
                                      children: [
                                        Container(
                                          padding: const EdgeInsets.all(10),
                                          decoration: BoxDecoration(
                                            color: primaryColor.withValues(alpha: 0.1),
                                            borderRadius: BorderRadius.circular(12),
                                          ),
                                          child: Icon(Icons.class_rounded, color: primaryColor, size: 24),
                                        ),
                                        SizedBox(width: 14),
                                        Expanded(
                                          child: Column(
                                            crossAxisAlignment: CrossAxisAlignment.start,
                                            children: [
                                              Text(className, style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15, color: textPrimary)),
                                              SizedBox(height: 4),
                                              Text(timeText, style: TextStyle(color: textSecondary, fontSize: 12)),
                                            ],
                                          ),
                                        ),
                                        Container(
                                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                                          decoration: BoxDecoration(
                                            color: AppTheme.mint.withValues(alpha: 0.12),
                                            borderRadius: BorderRadius.circular(20),
                                            border: Border.all(color: AppTheme.mint.withValues(alpha: 0.25)),
                                          ),
                                          child: Text('حاضر', style: TextStyle(color: Color(0xFF087F75), fontSize: 11, fontWeight: FontWeight.bold)),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      );
                    },
                  );
                }).toList(),
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildBottomNav() {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      height: 90,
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
      child: SafeArea(
        top: false,
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            _buildNavItem(Icons.home_rounded, Icons.home_outlined, 'الرئيسية', 0),
            _buildNavItem(Icons.history_rounded, Icons.history_outlined, 'السجل', 1),
            Container(width: 60),
            _buildNavItem(Icons.analytics_rounded, Icons.analytics_outlined, 'التقارير', 2),
            _buildNavItem(Icons.person_rounded, Icons.person_outline_rounded, 'حسابي', 3),
          ],
        ),
      ),
    );
  }

  Widget _buildNavItem(IconData activeIcon, IconData inactiveIcon, String label, int index) {
    final isSelected = _selectedIndex == index;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final color = isSelected
        ? primaryColor
        : (isDark ? AppTheme.darkMuted : const Color(0xFFADB5C7));
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => setState(() => _selectedIndex = index),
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
                color: color,
                size: 22,
              ),
            ),
            SizedBox(height: 2),
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: color,
                  fontSize: 10,
                  fontWeight: isSelected ? FontWeight.w800 : FontWeight.w500,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SummaryPill extends StatelessWidget {
  final String label;
  final String value;
  const _SummaryPill({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(value, style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 22)),
        SizedBox(height: 2),
        Text(label, style: TextStyle(color: Colors.white.withValues(alpha: 0.8), fontSize: 11)),
      ],
    );
  }
}



