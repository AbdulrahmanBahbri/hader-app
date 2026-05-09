import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:geolocator/geolocator.dart';
import 'dart:convert';
import '../theme/app_theme.dart';

class ScanQrScreen extends StatefulWidget {
  const ScanQrScreen({super.key});

  @override
  State<ScanQrScreen> createState() => _ScanQrScreenState();
}

class _ScanQrScreenState extends State<ScanQrScreen> {
  final MobileScannerController cameraController = MobileScannerController();
  bool _isProcessing = false;
  double _zoomScale = 0.0;

  @override
  void dispose() {
    cameraController.dispose();
    super.dispose();
  }

  void _onDetect(BarcodeCapture capture) async {
    if (_isProcessing) return;

    final List<Barcode> barcodes = capture.barcodes;
    if (barcodes.isEmpty) return;

    final String? rawValue = barcodes.first.rawValue;
    if (rawValue == null) return;

    setState(() => _isProcessing = true);

    try {
      final Map<String, dynamic> data = jsonDecode(rawValue);
      final String? lectureId = data['lectureId'];

      if (lectureId == null) throw Exception('رمز QR غير صالح');

      final user = FirebaseAuth.instance.currentUser;
      if (user == null) throw Exception('يجب تسجيل الدخول أولاً');

      // Get student name from Firestore
      final userDoc = await FirebaseFirestore.instance.collection('users').doc(user.uid).get();
      if (!userDoc.exists) throw Exception('بيانات المستخدم غير موجودة');

      final String studentName = userDoc.data()?['name'] ?? 'طالب';

      // Check lecture exists and is active
      final docRef = FirebaseFirestore.instance.collection('lectures').doc(lectureId);
      final docSnap = await docRef.get();

      if (!docSnap.exists) throw Exception('المحاضرة غير موجودة');

      final lectureData = docSnap.data()!;
      if (lectureData['isActive'] != true) throw Exception('هذه المحاضرة منتهية');

      // Location Check
      if (lectureData['latitude'] != null && lectureData['longitude'] != null) {
        bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
        if (!serviceEnabled) {
          if (mounted) {
            showDialog(
              context: context,
              builder: (ctx) => AlertDialog(
                title: const Text('تفعيل الموقع', textAlign: TextAlign.right),
                content: const Text('خدمات الموقع معطلة. يرجى تفعيل الـ GPS لتتمكن من تسجيل الحضور.', textAlign: TextAlign.right),
                actions: [
                  TextButton(
                    onPressed: () {
                      Navigator.pop(ctx);
                      setState(() => _isProcessing = false);
                    },
                    child: const Text('إلغاء'),
                  ),
                  TextButton(
                    onPressed: () async {
                      Navigator.pop(ctx);
                      await Geolocator.openLocationSettings();
                      setState(() => _isProcessing = false);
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
        double distanceInMeters = Geolocator.distanceBetween(
          position.latitude,
          position.longitude,
          lectureData['latitude'] as double,
          lectureData['longitude'] as double,
        );

        if (distanceInMeters > 300) {
          throw Exception('أنت بعيد جداً عن القاعة الدراسية (المسافة: ${distanceInMeters.toStringAsFixed(1)} متر). الحد الأقصى 300 متر.');
        }
      }

      // Check if already attended
      final attendedList = List<Map<String, dynamic>>.from(lectureData['attendedStudents'] ?? []);
      if (attendedList.any((s) => s['uid'] == user.uid)) throw Exception('تم تسجيل حضورك مسبقاً');

      // Save: uid + name only (no student ID)
      await docRef.update({
        'attendedStudents': FieldValue.arrayUnion([
          {
            'uid': user.uid,
            'name': studentName,
          }
        ]),
        'attendedStudentIds': FieldValue.arrayUnion([user.uid]),
      });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Row(
              children: [
                Icon(Icons.check_circle, color: Colors.white),
                SizedBox(width: 10),
                Text('تم تسجيل حضور $studentName ✓', style: TextStyle(color: Colors.white)),
              ],
            ),
            backgroundColor: Colors.green.shade600,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          ),
        );
        Navigator.pop(context);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Row(
              children: [
                Icon(Icons.error_outline, color: Colors.white),
                SizedBox(width: 10),
                Expanded(child: Text('$e', style: TextStyle(color: Colors.white))),
              ],
            ),
            backgroundColor: Colors.red.shade600,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          ),
        );
      }
      Future.delayed(const Duration(seconds: 2), () {
        if (mounted) setState(() => _isProcessing = false);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: context.ink,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        foregroundColor: Colors.white,
        title: Text(
          'مسح رمز QR للحضور',
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.w900),
        ),
        centerTitle: true,
        elevation: 0,
      ),
      body: Stack(
        children: [
          GestureDetector(
            onScaleStart: (details) {
              // Store our own tracked zoom level when the pinch gesture starts
              // No need to ask the controller for it
            },
            onScaleUpdate: (details) {
              // Using our own tracked _zoomScale as the base to add onto
              double newZoom = _zoomScale + (details.scale > 1.0 ? 0.02 : -0.02);
              newZoom = newZoom.clamp(0.0, 1.0);
              
              if (newZoom != _zoomScale) {
                _zoomScale = newZoom;
                cameraController.setZoomScale(newZoom);
              }
            },
            child: MobileScanner(
              controller: cameraController,
              onDetect: _onDetect,
            ),
          ),
          // Overlay with scanner frame
          Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 260,
                  height: 260,
                  decoration: BoxDecoration(
                    border: Border.all(color: AppTheme.primary, width: 3),
                    borderRadius: BorderRadius.circular(24),
                  ),
                  child: Stack(
                    children: [
                      // Corner decorations
                      for (final alignment in [
                        Alignment.topLeft,
                        Alignment.topRight,
                        Alignment.bottomLeft,
                        Alignment.bottomRight,
                      ])
                        Align(
                          alignment: alignment,
                          child: Container(
                            width: 28,
                            height: 28,
                            decoration: BoxDecoration(
                              border: Border(
                                top: alignment.y == -1 ? const BorderSide(color: AppTheme.primary, width: 4) : BorderSide.none,
                                bottom: alignment.y == 1 ? const BorderSide(color: AppTheme.primary, width: 4) : BorderSide.none,
                                left: alignment.x == -1 ? const BorderSide(color: AppTheme.primary, width: 4) : BorderSide.none,
                                right: alignment.x == 1 ? const BorderSide(color: AppTheme.primary, width: 4) : BorderSide.none,
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
                SizedBox(height: 24),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                  decoration: BoxDecoration(
                    color: Colors.black.withValues(alpha: 0.5),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    'وجّه الكاميرا نحو رمز QR',
                    style: TextStyle(color: Colors.white, fontSize: 15, fontWeight: FontWeight.w700),
                  ),
                ),
              ],
            ),
          ),
          if (_isProcessing)
            Container(
              color: Colors.black.withValues(alpha: 0.7),
              child: Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    CircularProgressIndicator(color: Colors.white),
                    SizedBox(height: 16),
                    Text('جاري تسجيل الحضور...', style: TextStyle(color: Colors.white, fontSize: 16)),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}

