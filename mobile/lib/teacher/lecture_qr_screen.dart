import 'package:flutter/material.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:geolocator/geolocator.dart';
import '../models/lecture_model.dart';
import '../theme/app_theme.dart';
import 'dart:convert';

class LectureQrScreen extends StatefulWidget {
  final String classId;
  final String className;
  final String? existingLectureId;

  const LectureQrScreen({
    super.key,
    required this.classId,
    required this.className,
    this.existingLectureId,
  });

  @override
  State<LectureQrScreen> createState() => _LectureQrScreenState();
}

class _LectureQrScreenState extends State<LectureQrScreen> {
  String? _lectureId;
  bool _isLoading = true;

  final Color primaryColor = AppTheme.primary;

  @override
  void initState() {
    super.initState();
    if (widget.existingLectureId != null) {
      _lectureId = widget.existingLectureId;
      _resumeLecture();
    } else {
      _startLecture();
    }
  }

  Future<void> _resumeLecture() async {
    if (mounted) {
      setState(() {
        _isLoading = false;
      });
    }
  }

  Future<void> _startLecture() async {
    try {
      // Location Check
      bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        if (mounted) {
          showDialog(
            context: context,
            barrierDismissible: false,
            builder: (ctx) => AlertDialog(
              title: const Text('تفعيل الموقع', textAlign: TextAlign.right),
              content: const Text('خدمات الموقع معطلة. يرجى تفعيل الـ GPS لتتمكن من إنشاء رمز الـ QR للمحاضرة.', textAlign: TextAlign.right),
              actions: [
                TextButton(
                  onPressed: () {
                    Navigator.pop(ctx); // Close dialog
                    Navigator.pop(context); // Go back to previous screen
                  },
                  child: const Text('إلغاء'),
                ),
                TextButton(
                  onPressed: () async {
                    Navigator.pop(ctx); // Close dialog
                    await Geolocator.openLocationSettings();
                    Navigator.pop(context); // Go back to previous screen so they can try again
                  },
                  child: const Text('الإعدادات', style: TextStyle(color: AppTheme.primary, fontWeight: FontWeight.bold)),
                ),
              ],
            ),
          );
        }
        return;
      }

      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
        if (permission == LocationPermission.denied) {
          throw Exception('تم رفض صلاحية الموقع.');
        }
      }
      
      if (permission == LocationPermission.deniedForever) {
        throw Exception('صلاحيات الموقع مرفوضة دائماً.');
      } 

      Position position = await Geolocator.getCurrentPosition();

      final docRef = FirebaseFirestore.instance.collection('lectures').doc();
      final newLecture = LectureModel(
        id: docRef.id,
        classId: widget.classId,
        startTime: DateTime.now(),
        isActive: true,
        attendedStudentIds: [],
      );

      final data = newLecture.toMap();
      data['attendedStudents'] = []; // New field: list of {uid, studentId, name}
      data['latitude'] = position.latitude;
      data['longitude'] = position.longitude;

      await docRef.set(data);

      if (mounted) {
        setState(() {
          _lectureId = docRef.id;
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error starting lecture: $e')),
        );
        Navigator.pop(context);
      }
    }
  }

  Future<void> _endLecture() async {
    if (_lectureId == null) return;

    // Get final attendance data before ending
    final docSnap = await FirebaseFirestore.instance.collection('lectures').doc(_lectureId).get();
    final lectureData = docSnap.data();

    await FirebaseFirestore.instance.collection('lectures').doc(_lectureId).update({
      'isActive': false,
      'endTime': Timestamp.now(),
    });

    if (mounted && lectureData != null) {
      // Build master roster dynamically for this class
      final allLecturesSnap = await FirebaseFirestore.instance
          .collection('lectures')
          .where('classId', isEqualTo: widget.classId)
          .get();
          
      final Map<String, String> masterRoster = {};
      for (final doc in allLecturesSnap.docs) {
        final data = doc.data();
        final attended = List<Map<String, dynamic>>.from(data['attendedStudents'] ?? []);
        for (final s in attended) {
          masterRoster[s['uid'] as String] = s['name'] as String;
        }
      }

      // Get present and absent students
      final attendedStudents = List<Map<String, dynamic>>.from(lectureData['attendedStudents'] ?? []);
      final attendedUids = attendedStudents.map((s) => s['uid'] as String).toSet();
      
      final absentStudents = masterRoster.entries
          .where((e) => !attendedUids.contains(e.key))
          .map((e) => e.value)
          .toList()
        ..sort();

      await showDialog(
        context: context,
        barrierDismissible: false,
        builder: (ctx) => Directionality(
          textDirection: TextDirection.rtl,
          child: AlertDialog(
            title: const Text('ملخص المحاضرة', style: TextStyle(fontWeight: FontWeight.bold)),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Present count
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.green.shade50,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      children: [
                        Icon(Icons.check_circle, color: Colors.green.shade700),
                        const SizedBox(width: 8),
                        Text('الطلاب الحاضرون: ${attendedStudents.length}', style: TextStyle(fontWeight: FontWeight.bold, color: Colors.green.shade700, fontSize: 16)),
                      ],
                    ),
                  ),
                  if (absentStudents.isNotEmpty) ...[
                    const SizedBox(height: 8),
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Colors.red.shade50,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Row(
                        children: [
                          Icon(Icons.cancel, color: Colors.red.shade700),
                          const SizedBox(width: 8),
                          Text('الطلاب الغائبون: ${absentStudents.length}', style: TextStyle(fontWeight: FontWeight.bold, color: Colors.red.shade700, fontSize: 16)),
                        ],
                      ),
                    ),
                  ],
                  if (attendedStudents.isNotEmpty) ...[
                    const SizedBox(height: 16),
                    const Text('✅ أسماء الحضور:', style: TextStyle(fontWeight: FontWeight.bold)),
                    const SizedBox(height: 4),
                    ...attendedStudents.asMap().entries.map((e) => Padding(
                      padding: const EdgeInsets.only(bottom: 4),
                      child: Text('  ${e.key + 1}. ${e.value['name']}', style: const TextStyle(fontSize: 14)),
                    )),
                  ],
                  if (absentStudents.isNotEmpty) ...[
                    const SizedBox(height: 16),
                    const Text('❌ أسماء الغياب:', style: TextStyle(fontWeight: FontWeight.bold, color: Colors.red)),
                    const SizedBox(height: 4),
                    ...absentStudents.asMap().entries.map((e) => Padding(
                      padding: const EdgeInsets.only(bottom: 4),
                      child: Text('  ${e.key + 1}. ${e.value}', style: const TextStyle(fontSize: 14)),
                    )),
                  ],
                ],
              ),
            ),
            actions: [
              ElevatedButton(
                onPressed: () {
                  Navigator.pop(ctx);
                  Navigator.pop(context);
                },
                style: ElevatedButton.styleFrom(backgroundColor: primaryColor, foregroundColor: Colors.white),
                child: const Text('إغلاق'),
              ),
            ],
          ),
        ),
      );
    } else if (mounted) {
      Navigator.pop(context);
    }
  }

  String get qrData {
    if (_lectureId == null) return '';
    final data = {
      'classId': widget.classId,
      'className': widget.className,
      'lectureId': _lectureId,
      'timestamp': DateTime.now().millisecondsSinceEpoch,
    };
    return jsonEncode(data);
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        appBar: AppBar(
          title: Text('محاضرة: ${widget.className}'),
          centerTitle: true,
        ),
        body: Center(
          child: SingleChildScrollView(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Text(
                  'امسح رمز QR للحضور',
                  style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 10),
                const Text(
                  'اطلب من الطلاب فتح التطبيق ومسح الرمز.',
                  style: TextStyle(color: Colors.grey),
                ),
                const SizedBox(height: 30),
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    boxShadow: const [
                      BoxShadow(color: Colors.black12, blurRadius: 10, offset: Offset(0, 5)),
                    ],
                  ),
                  child: QrImageView(
                    data: qrData,
                    version: QrVersions.auto,
                    size: 260.0,
                    backgroundColor: Colors.white,
                  ),
                ),
                const SizedBox(height: 30),
                // Live Student Count with details
                StreamBuilder<DocumentSnapshot>(
                  stream: FirebaseFirestore.instance.collection('lectures').doc(_lectureId).snapshots(),
                  builder: (context, snapshot) {
                    if (!snapshot.hasData || snapshot.data?.data() == null) {
                      return const Text('الطلاب الحاضرين: 0', style: TextStyle(fontSize: 18));
                    }
                    final data = snapshot.data!.data() as Map<String, dynamic>;
                    final attendedStudents = List<Map<String, dynamic>>.from(data['attendedStudents'] ?? []);

                    return Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 24),
                      child: Column(
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              _buildCountCard('إجمالي الحضور', '${attendedStudents.length}', Colors.green),
                            ],
                          ),
                          if (attendedStudents.isNotEmpty) ...[
                            const SizedBox(height: 16),
                            Container(
                              width: double.infinity,
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: Colors.green.shade50,
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Text('آخر من سجل:', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12)),
                                  Text(
                                    '${attendedStudents.last['name']}',
                                    style: TextStyle(color: Colors.green.shade700, fontSize: 14),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ],
                      ),
                    );
                  },
                ),
                const SizedBox(height: 30),
                ElevatedButton.icon(
                  onPressed: _endLecture,
                  icon: const Icon(Icons.stop),
                  label: const Text('إنهاء المحاضرة', style: TextStyle(fontSize: 16)),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.red.shade100,
                    foregroundColor: Colors.red.shade900,
                    padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 16),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                ),
                const SizedBox(height: 20),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildCountCard(String label, String count, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 20),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        children: [
          Text(count, style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: color)),
          Text(label, style: TextStyle(fontSize: 12, color: color)),
        ],
      ),
    );
  }
}


