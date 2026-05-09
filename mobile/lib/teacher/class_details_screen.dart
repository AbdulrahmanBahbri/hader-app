import 'package:flutter/material.dart';
import '../models/class_model.dart';
import '../theme/app_theme.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'lecture_qr_screen.dart';

class ClassDetailsScreen extends StatefulWidget {
  final ClassModel classModel;
  const ClassDetailsScreen({super.key, required this.classModel});

  @override
  State<ClassDetailsScreen> createState() => _ClassDetailsScreenState();
}

class _ClassDetailsScreenState extends State<ClassDetailsScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  /// Builds master roster from ALL lectures — sorted alphabetically.
  /// Returns [{uid, name}, ...]
  List<Map<String, dynamic>> _buildMasterRoster(List<QueryDocumentSnapshot> lectures) {
    final Map<String, String> seen = {};
    for (final doc in lectures) {
      final data = doc.data() as Map<String, dynamic>;
      final attended = List<Map<String, dynamic>>.from(data['attendedStudents'] ?? []);
      for (final s in attended) {
        final uid = s['uid'] as String?;
        final name = s['name'] as String?;
        if (uid != null && name != null && uid.isNotEmpty && name.isNotEmpty) {
          seen[uid] = name;
        }
      }
    }
    return seen.entries
        .map((e) => {'uid': e.key, 'name': e.value})
        .toList()
      ..sort((a, b) => (a['name'] as String).compareTo(b['name'] as String));
  }

  Future<void> _deleteLecture(BuildContext context, String lectureId) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('تأكيد الحذف'),
        content: Text('هل أنت متأكد من حذف هذه المحاضرة؟ لا يمكن التراجع عن هذه الخطوة.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text('إلغاء'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            child: Text('حذف', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );

    if (confirm == true) {
      try {
        await FirebaseFirestore.instance.collection('lectures').doc(lectureId).delete();
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('تم حذف المحاضرة بنجاح')));
        }
      } catch (e) {
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('حدث خطأ أثناء الحذف: $e')));
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final Color primaryColor = AppTheme.primary;

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: Theme.of(context).scaffoldBackgroundColor,
        appBar: AppBar(
          title: Text(widget.classModel.className,
              style: TextStyle(fontWeight: FontWeight.bold)),
          centerTitle: true,
          backgroundColor: Colors.transparent,
          foregroundColor: context.ink,
          elevation: 0,
          bottom: TabBar(
            controller: _tabController,
            labelColor: primaryColor,
            unselectedLabelColor: Theme.of(context).brightness == Brightness.dark
                ? AppTheme.darkMuted
                : Colors.grey.shade500,
            indicatorColor: primaryColor,
            indicatorWeight: 3,
            tabs: const [
              Tab(icon: Icon(Icons.history_outlined), text: 'المحاضرات'),
              Tab(icon: Icon(Icons.people_alt_outlined), text: 'كشف الحضور'),
            ],
          ),
        ),
        body: StreamBuilder<QuerySnapshot>(
          stream: FirebaseFirestore.instance
              .collection('lectures')
              .where('classId', isEqualTo: widget.classModel.id)
              .snapshots(),
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return Center(child: CircularProgressIndicator());
            }

            final allDocs = snapshot.data?.docs ?? [];
            final sortedDocs = List<QueryDocumentSnapshot>.from(allDocs)
              ..sort((a, b) {
                final aTime = (a.data() as Map<String, dynamic>)['startTime'] as Timestamp?;
                final bTime = (b.data() as Map<String, dynamic>)['startTime'] as Timestamp?;
                if (aTime == null || bTime == null) return 0;
                return bTime.compareTo(aTime);
              });

            final masterRoster = _buildMasterRoster(allDocs);
            final totalLectures = allDocs.length;

            return Column(
              children: [
                // Header card
                _buildHeaderCard(primaryColor, sortedDocs, masterRoster),
                // Start lecture button
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                  child: ElevatedButton.icon(
                    onPressed: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => LectureQrScreen(
                            classId: widget.classModel.id,
                            className: widget.classModel.className,
                          ),
                        ),
                      );
                    },
                    icon: Icon(Icons.qr_code_2, size: 24),
                    label: Text('بدء محاضرة جديدة',
                        style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                    style: ElevatedButton.styleFrom(
                      minimumSize: const Size(double.infinity, 50),
                      backgroundColor: Colors.green.shade600,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                      elevation: 2,
                    ),
                  ),
                ),
                // Tabs
                Expanded(
                  child: TabBarView(
                    controller: _tabController,
                    children: [
                      // TAB 1: Lecture History
                      _buildLecturesTab(sortedDocs, masterRoster, primaryColor),
                      // TAB 2: Roster Sheet
                      _buildRosterTab(masterRoster, allDocs, totalLectures, primaryColor),
                    ],
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _buildHeaderCard(Color primaryColor, List<QueryDocumentSnapshot> sortedDocs,
      List<Map<String, dynamic>> masterRoster) {
    return Container(
      margin: const EdgeInsets.fromLTRB(20, 16, 20, 0),
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [primaryColor, primaryColor.withValues(alpha: 0.75)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(18),
        boxShadow: [
          BoxShadow(
              color: primaryColor.withValues(alpha: 0.3),
              blurRadius: 10,
              offset: const Offset(0, 4))
        ],
      ),
      child: Row(
        children: [
          Icon(Icons.class_, color: Colors.white, size: 28),
          SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(widget.classModel.className,
                    style: TextStyle(
                        fontSize: 16, fontWeight: FontWeight.bold, color: Colors.white)),
                if (widget.classModel.scheduledDays.isNotEmpty)
                  Text(widget.classModel.scheduledDays.join(' · '),
                      style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.8), fontSize: 12)),
              ],
            ),
          ),
          SizedBox(width: 10),
          _StatPill(label: 'محاضرات', value: '${sortedDocs.length}'),
          SizedBox(width: 8),
          _StatPill(label: 'طلاب', value: '${masterRoster.length}'),
        ],
      ),
    );
  }

  // ─────────────── TAB 1: Lecture History ───────────────
  Widget _buildLecturesTab(List<QueryDocumentSnapshot> sortedDocs,
      List<Map<String, dynamic>> masterRoster, Color primaryColor) {
    if (sortedDocs.isEmpty) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.event_note, size: 60, color: Colors.grey.shade300),
            SizedBox(height: 12),
            Text('لا توجد محاضرات بعد',
                style: TextStyle(color: Colors.grey.shade400, fontSize: 15)),
          ],
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
      itemCount: sortedDocs.length,
      itemBuilder: (context, index) {
        final lectureNumber = sortedDocs.length - index;
        final doc = sortedDocs[index];
        final data = doc.data() as Map<String, dynamic>;
        final startTime = (data['startTime'] as Timestamp?)?.toDate();
        final endTime = (data['endTime'] as Timestamp?)?.toDate();
        final isActive = data['isActive'] ?? false;
        final attendedStudents =
            List<Map<String, dynamic>>.from(data['attendedStudents'] ?? []);
        final attendedUids = attendedStudents.map((s) => s['uid'] as String).toSet();

        final attendedFromRoster = masterRoster.asMap().entries
            .where((e) => attendedUids.contains(e.value['uid']))
            .toList();
        final absentFromRoster = masterRoster.asMap().entries
            .where((e) => !attendedUids.contains(e.value['uid']))
            .toList();

        String dateStr = '';
        String durationStr = '';
        if (startTime != null) {
          dateStr =
              '${startTime.day}/${startTime.month}/${startTime.year}  ${startTime.hour}:${startTime.minute.toString().padLeft(2, '0')}';
          if (endTime != null) {
            final duration = endTime.difference(startTime);
            durationStr = '${duration.inMinutes} دقيقة';
          }
        }

        return Container(
          margin: const EdgeInsets.only(bottom: 12),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
                color: isActive ? Colors.green.shade200 : Colors.grey.shade100),
            boxShadow: const [
              BoxShadow(color: Colors.black12, blurRadius: 6, offset: Offset(0, 2))
            ],
          ),
          child: ExpansionTile(
            tilePadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
            childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            leading: Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: isActive
                    ? Colors.green.shade50
                    : primaryColor.withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(
                isActive ? Icons.radio_button_checked : Icons.check_circle_outline,
                color: isActive ? Colors.green.shade600 : primaryColor,
                size: 22,
              ),
            ),
            title: Text('محاضرة $lectureNumber',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
            subtitle: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(dateStr,
                    style: TextStyle(color: Colors.grey.shade500, fontSize: 12)),
                SizedBox(height: 3),
                Row(
                  children: [
                    _AttendancePill(
                        label: 'حاضر ${attendedFromRoster.length}',
                        color: Colors.green),
                    SizedBox(width: 6),
                    if (masterRoster.isNotEmpty)
                      _AttendancePill(
                          label: 'غائب ${absentFromRoster.length}',
                          color: Colors.red),
                  ],
                ),
              ],
            ),
            children: [
              if (durationStr.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Row(
                    children: [
                      Icon(Icons.timer_outlined, size: 14, color: Colors.grey.shade500),
                      SizedBox(width: 4),
                      Text('المدة: $durationStr',
                          style:
                              TextStyle(color: Colors.grey.shade500, fontSize: 13)),
                    ],
                  ),
                ),
              if (attendedFromRoster.isNotEmpty) ...[
                _SectionHeader(label: '✅ الحاضرون', color: Colors.green.shade700),
                SizedBox(height: 8),
                ...attendedFromRoster.map((e) => _StudentRow(
                    number: e.key + 1,
                    name: e.value['name'] as String,
                    isPresent: true)),
              ],
              if (absentFromRoster.isNotEmpty) ...[
                SizedBox(height: 10),
                _SectionHeader(label: '❌ الغائبون', color: Colors.red.shade700),
                SizedBox(height: 8),
                ...absentFromRoster.map((e) => _StudentRow(
                    number: e.key + 1,
                    name: e.value['name'] as String,
                    isPresent: false)),
              ],
              if (attendedFromRoster.isEmpty && masterRoster.isEmpty)
                Text('لا يوجد بيانات حضور',
                    style: TextStyle(color: Colors.grey.shade400, fontSize: 13)),
              SizedBox(height: 12),
              Align(
                alignment: Alignment.centerLeft,
                child: TextButton.icon(
                  onPressed: () => _deleteLecture(context, doc.id),
                  icon: Icon(Icons.delete_outline, color: Colors.red, size: 20),
                  label: Text('حذف المحاضرة', style: TextStyle(color: Colors.red, fontWeight: FontWeight.bold)),
                  style: TextButton.styleFrom(
                    backgroundColor: Colors.red.withValues(alpha: 0.1),
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  // ─────────────── TAB 2: Roster Sheet ───────────────
  Widget _buildRosterTab(List<Map<String, dynamic>> masterRoster,
      List<QueryDocumentSnapshot> allLectures, int totalLectures, Color primaryColor) {
    if (masterRoster.isEmpty) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.people_outline, size: 60, color: Colors.grey.shade300),
            SizedBox(height: 12),
            Text('لا يوجد طلاب مسجلون بعد',
                style: TextStyle(color: Colors.grey.shade400, fontSize: 15)),
            SizedBox(height: 8),
            Text('سيظهر الطلاب هنا بعد مسح QR أول مرة',
                style: TextStyle(color: Colors.grey.shade400, fontSize: 12)),
          ],
        ),
      );
    }

    // Build per-student stats
    // For each student: count how many lectures they attended
    final Map<String, int> attendedCount = {};
    for (final doc in allLectures) {
      final data = doc.data() as Map<String, dynamic>;
      final attended = List<Map<String, dynamic>>.from(data['attendedStudents'] ?? []);
      for (final s in attended) {
        final uid = s['uid'] as String?;
        if (uid != null) {
          attendedCount[uid] = (attendedCount[uid] ?? 0) + 1;
        }
      }
    }

    return Column(
      children: [
        // Summary bar
        Container(
          margin: const EdgeInsets.fromLTRB(20, 12, 20, 0),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: Colors.grey.shade100),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              _RosterStat(
                  label: 'إجمالي الطلاب',
                  value: '${masterRoster.length}',
                  color: primaryColor),
              Container(width: 1, height: 30, color: context.ink.withValues(alpha: 0.1)),
              _RosterStat(
                  label: 'إجمالي المحاضرات',
                  value: '$totalLectures',
                  color: Colors.orange),
            ],
          ),
        ),
        SizedBox(height: 12),
        // Table header
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Row(
            children: [
              SizedBox(
                width: 36,
                child: Text('#',
                    style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                        color: Colors.grey.shade500)),
              ),
              Expanded(
                child: Text('اسم الطالب',
                    style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                        color: Colors.grey.shade500)),
              ),
              SizedBox(
                width: 52,
                child: Text('حضر',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                        color: Colors.green.shade600)),
              ),
              SizedBox(
                width: 52,
                child: Text('غاب',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                        color: Colors.red.shade500)),
              ),
              SizedBox(
                width: 52,
                child: Text('%',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                        color: Colors.grey.shade500)),
              ),
            ],
          ),
        ),
        SizedBox(height: 6),
        Expanded(
          child: ListView.builder(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
            itemCount: masterRoster.length,
            itemBuilder: (context, index) {
              final student = masterRoster[index];
              final uid = student['uid'] as String;
              final name = student['name'] as String;
              final attended = attendedCount[uid] ?? 0;
              final absent = totalLectures - attended;
              final pct = totalLectures > 0
                  ? ((attended / totalLectures) * 100).round()
                  : 0;

              Color pctColor = Colors.green.shade600;
              if (pct < 75) pctColor = Colors.orange.shade600;
              if (pct < 50) pctColor = Colors.red.shade600;

              return Container(
                margin: const EdgeInsets.only(bottom: 8),
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.grey.shade100),
                  boxShadow: const [
                    BoxShadow(
                        color: Colors.black12, blurRadius: 4, offset: Offset(0, 1))
                  ],
                ),
                child: Row(
                  children: [
                    // Number circle
                    Container(
                      width: 28,
                      height: 28,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: primaryColor.withValues(alpha: 0.08),
                        shape: BoxShape.circle,
                      ),
                      child: Text('${index + 1}',
                          style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.bold,
                              color: primaryColor)),
                    ),
                    SizedBox(width: 8),
                    Expanded(
                      child: Text(name,
                          style: TextStyle(
                              fontSize: 14, fontWeight: FontWeight.w500)),
                    ),
                    // Attended
                    SizedBox(
                      width: 52,
                      child: Text('$attended',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.bold,
                              color: Colors.green.shade600)),
                    ),
                    // Absent
                    SizedBox(
                      width: 52,
                      child: Text('$absent',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.bold,
                              color: absent > 0
                                  ? Colors.red.shade500
                                  : Colors.grey.shade400)),
                    ),
                    // Percentage
                    SizedBox(
                      width: 52,
                      child: Text('$pct%',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.bold,
                              color: pctColor)),
                    ),
                  ],
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}

// ───── Reusable small widgets ─────

class _StatPill extends StatelessWidget {
  final String label;
  final String value;
  const _StatPill({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.2),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.white.withValues(alpha: 0.4)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(value,
              style: TextStyle(
                  color: Colors.white, fontWeight: FontWeight.bold, fontSize: 15)),
          Text(label,
              style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.8), fontSize: 10)),
        ],
      ),
    );
  }
}

class _AttendancePill extends StatelessWidget {
  final String label;
  final Color color;
  const _AttendancePill({required this.label, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(label,
          style: TextStyle(
              color: color.withValues(alpha: 0.9),
              fontSize: 11,
              fontWeight: FontWeight.bold)),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  final String label;
  final Color color;
  const _SectionHeader({required this.label, required this.color});

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.centerRight,
      child: Text(label,
          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: color)),
    );
  }
}

class _StudentRow extends StatelessWidget {
  final int number;
  final String name;
  final bool isPresent;
  const _StudentRow(
      {required this.number, required this.name, required this.isPresent});

  @override
  Widget build(BuildContext context) {
    final color = isPresent ? Colors.green : Colors.red;
    return Container(
      margin: const EdgeInsets.only(bottom: 6),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.05),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: color.withValues(alpha: 0.15)),
      ),
      child: Row(
        children: [
          Container(
            width: 26,
            height: 26,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.12),
              shape: BoxShape.circle,
            ),
            child: Text('$number',
                style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                    color: color.withValues(alpha: 0.9))),
          ),
          SizedBox(width: 10),
          Expanded(
              child: Text(name,
                  style: TextStyle(fontSize: 14, fontWeight: FontWeight.w500))),
          Icon(isPresent ? Icons.check_circle : Icons.cancel,
              color: color.withValues(alpha: 0.7), size: 18),
        ],
      ),
    );
  }
}

class _RosterStat extends StatelessWidget {
  final String label;
  final String value;
  final Color color;
  const _RosterStat(
      {required this.label, required this.value, required this.color});

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(value,
            style: TextStyle(
                fontSize: 22, fontWeight: FontWeight.bold, color: color)),
        Text(label,
            style: TextStyle(fontSize: 12, color: Colors.grey.shade500)),
      ],
    );
  }
}


