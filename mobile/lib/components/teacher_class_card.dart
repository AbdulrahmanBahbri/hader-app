import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../theme/app_theme.dart';

class TeacherClassCard extends StatelessWidget {
  final Map<String, dynamic> classData;
  final bool isToday;
  final VoidCallback onDetailsPressed;
  final VoidCallback onDeletePressed;
  final VoidCallback onStartLecturePressed;

  const TeacherClassCard({
    super.key,
    required this.classData,
    required this.isToday,
    required this.onDetailsPressed,
    required this.onDeletePressed,
    required this.onStartLecturePressed,
  });

  @override
  Widget build(BuildContext context) {
    final String classId = classData['id'];
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final cardColor = isDark ? AppTheme.darkSurface : Colors.white;
    final borderColor = isDark ? const Color(0xFF27314A) : const Color(0xFFE8EEF7);
    final textPrimary = isDark ? AppTheme.darkInk : context.ink;
    final textSecondary = isDark ? AppTheme.darkMuted : context.muted;

    return RepaintBoundary(
      child: Container(
        decoration: BoxDecoration(
          color: cardColor.withValues(alpha: isDark ? 0.96 : 0.98),
          borderRadius: BorderRadius.circular(26),
          border: Border.all(
            color: isToday
                ? AppTheme.primary.withValues(alpha: 0.24)
                : borderColor,
          ),
          boxShadow: [
            BoxShadow(
              color: isToday
                  ? AppTheme.primary.withValues(alpha: 0.14)
                  : Colors.black.withValues(alpha: isDark ? 0.22 : 0.04),
              blurRadius: 24,
              offset: const Offset(0, 14),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(26),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 16, 8, 0),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        gradient: isToday ? AppGradients.hero : null,
                        color: isToday ? null : const Color(0xFFF1F5F9),
                        borderRadius: BorderRadius.circular(18),
                      ),
                      child: Icon(
                        Icons.class_rounded,
                        color: isToday ? Colors.white : textSecondary,
                        size: 26,
                      ),
                    ),
                    SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          if (isToday) const _TodayBadge(),
                          Text(
                            classData['title'],
                            style: TextStyle(
                              fontSize: 17,
                              fontWeight: FontWeight.w900,
                              color: textPrimary,
                            ),
                          ),
                        ],
                      ),
                    ),
                    PopupMenuButton<String>(
                      icon: Icon(Icons.more_vert_rounded, color: textSecondary),
                      onSelected: (value) {
                        if (value == 'details') onDetailsPressed();
                        if (value == 'delete') onDeletePressed();
                      },
                      itemBuilder: (context) => const [
                        PopupMenuItem(
                          value: 'details',
                          child: Text('تفاصيل الفصل'),
                        ),
                        PopupMenuItem(
                          value: 'delete',
                          child: Text(
                            'حذف الفصل',
                            style: TextStyle(color: AppTheme.danger),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              SizedBox(height: 12),
              StreamBuilder<QuerySnapshot>(
                stream: FirebaseFirestore.instance
                    .collection('lectures')
                    .where('classId', isEqualTo: classId)
                    .snapshots(),
                builder: (context, snap) {
                  final lectures = snap.data?.docs ?? [];
                  final totalLectures = lectures.length;

                  int totalAttended = 0;
                  for (final doc in lectures) {
                    final data = doc.data() as Map<String, dynamic>;
                    final ids =
                        List<String>.from(data['attendedStudentIds'] ?? []);
                    totalAttended += ids.length;
                  }
                  final avgAttendance = totalLectures > 0
                      ? (totalAttended / totalLectures).round()
                      : 0;

                  final hasActiveLecture = lectures.any(
                    (d) => (d.data() as Map<String, dynamic>)['isActive'] == true,
                  );

                  return Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: Column(
                      children: [
                        if (hasActiveLecture)
                          Container(
                            margin: const EdgeInsets.only(bottom: 10),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 9,
                            ),
                            decoration: BoxDecoration(
                              color: AppTheme.mint.withValues(alpha: 0.10),
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(
                                color: AppTheme.mint.withValues(alpha: 0.22),
                              ),
                            ),
                            child: Row(
                              children: [
                                Icon(Icons.circle, color: AppTheme.mint, size: 8),
                                SizedBox(width: 8),
                                Text(
                                  'محاضرة نشطة الآن',
                                  style: TextStyle(
                                    color: Color(0xFF087F75),
                                    fontWeight: FontWeight.w900,
                                    fontSize: 13,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        Row(
                          children: [
                            _MiniStat(
                              icon: Icons.play_circle_outline_rounded,
                              label: 'محاضرات',
                              value: '$totalLectures',
                            ),
                            SizedBox(width: 12),
                            _MiniStat(
                              icon: Icons.groups_2_outlined,
                              label: 'متوسط الحضور',
                              value: '$avgAttendance',
                            ),
                          ],
                        ),
                      ],
                    ),
                  );
                },
              ),
              SizedBox(height: 14),
              Divider(color: isDark ? const Color(0xFF27314A) : Colors.grey.shade100, height: 1),
              Padding(
                padding: const EdgeInsets.all(12),
                child: Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: onDetailsPressed,
                        icon: Icon(
                          Icons.bar_chart_rounded,
                          size: 18,
                          color: textSecondary,
                        ),
                        label: Text(
                          'التفاصيل',
                          style: TextStyle(
                            color: textSecondary,
                            fontWeight: FontWeight.w800,
                            fontSize: 13,
                          ),
                        ),
                        style: OutlinedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 11),
                          side: BorderSide(color: isDark ? const Color(0xFF2F3B55) : context.ink.withValues(alpha: 0.1)),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                      ),
                    ),
                    SizedBox(width: 10),
                    Expanded(
                      child: ElevatedButton.icon(
                        onPressed: onStartLecturePressed,
                        icon: Icon(
                          Icons.qr_code_scanner_rounded,
                          size: 18,
                          color: Colors.white,
                        ),
                        label: Text(
                          'بدء محاضرة',
                          style: TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w900,
                            fontSize: 13,
                          ),
                        ),
                        style: ElevatedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 11),
                          backgroundColor: AppTheme.primary,
                          elevation: 0,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _TodayBadge extends StatelessWidget {
  const _TodayBadge();

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 7),
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        color: AppTheme.mint.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppTheme.mint.withValues(alpha: 0.24)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.bolt_rounded, color: AppTheme.mint, size: 13),
          SizedBox(width: 4),
          Text(
            'اليوم',
            style: TextStyle(
              color: Color(0xFF087F75),
              fontSize: 10,
              fontWeight: FontWeight.w900,
            ),
          ),
        ],
      ),
    );
  }
}

class _MiniStat extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;

  const _MiniStat({
    required this.icon,
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: isDark ? const Color(0xFF1A2436) : const Color(0xFFF8FAFC),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: isDark ? const Color(0xFF27314A) : const Color(0xFFEFF3F8),
          ),
        ),
        child: Row(
          children: [
            Icon(icon, size: 17, color: AppTheme.primary),
            SizedBox(width: 7),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    value,
                    style: TextStyle(
                      fontWeight: FontWeight.w900,
                      fontSize: 15,
                      color: isDark ? AppTheme.darkInk : context.ink,
                    ),
                  ),
                  Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 10,
                      color: isDark ? AppTheme.darkMuted : context.muted,
                      fontWeight: FontWeight.w700,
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
}

