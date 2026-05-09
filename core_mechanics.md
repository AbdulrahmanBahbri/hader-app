# The Core Mechanics of Hader

Here are the 3 most important parts of the code that make the entire attendance application work. They represent the core data flow of the system.

## 1. Teacher Generating QR & Starting Lecture (LectureQrScreen)
*File: `lib/teacher/lecture_qr_screen.dart`*

This code runs when a teacher starts a class. It captures the teacher's exact GPS location, generates a unique lecture document in Firebase, and then displays the QR Code for students to scan.

```dart
Future<void> _startLecture() async {
  // 1. Get Teacher's exact Location
  Position position = await Geolocator.getCurrentPosition();

  // 2. Create a new lecture document in Firebase
  final docRef = FirebaseFirestore.instance.collection('lectures').doc();
  
  final data = {
    'id': docRef.id,
    'classId': widget.classId,
    'startTime': DateTime.now(),
    'isActive': true,
    'attendedStudents': [], // Will fill up as students scan
    'latitude': position.latitude,
    'longitude': position.longitude,
  };

  // 3. Save to database
  await docRef.set(data);

  // The UI then displays a QR Code containing this docRef.id!
}
```

---

## 2. Student Scanning & Validating Location (ScanQrScreen)
*File: `lib/student/scan_qr_screen.dart`*

This is the most critical logic in the app. It reads the QR code, checks if the lecture is still active, ensures the student is physically close to the teacher, and records their attendance.

```dart
void _onDetect(BarcodeCapture capture) async {
  // 1. Read QR Code
  final String? lectureId = jsonDecode(capture.barcodes.first.rawValue!)['lectureId'];

  // 2. Fetch Lecture from Firebase
  final docRef = FirebaseFirestore.instance.collection('lectures').doc(lectureId);
  final lectureData = (await docRef.get()).data()!;

  // 3. Verify Proximity (Anti-Cheat)
  Position studentPosition = await Geolocator.getCurrentPosition();
  double distanceInMeters = Geolocator.distanceBetween(
    studentPosition.latitude,
    studentPosition.longitude,
    lectureData['latitude'],
    lectureData['longitude'],
  );

  if (distanceInMeters > 30) {
    throw Exception('أنت بعيد جداً عن القاعة الدراسية. الحد الأقصى 30 متر.');
  }

  // 4. Save student to the attendance list
  await docRef.update({
    'attendedStudents': FieldValue.arrayUnion([
      {'uid': user.uid, 'name': studentName, 'timestamp': DateTime.now()}
    ])
  });
}
```

---

## 3. Role-Based Login & Security (LoginScreen)
*File: `lib/auth/login_screen.dart`*

Before anyone can scan or create a QR code, the app needs to securely log them in, check if they verified their email, and route them to the correct dashboard (Teacher or Student) based on their account type.

```dart
Future<void> _login() async {
  // 1. Authenticate with Firebase
  final userCredential = await FirebaseAuth.instance
      .signInWithEmailAndPassword(email: email, password: password);
  
  final user = userCredential.user!;

  // 2. Check if Email is Verified
  if (!user.emailVerified) {
    throw Exception('يرجى التحقق من بريدك الإلكتروني قبل تسجيل الدخول.');
  }

  // 3. Fetch Role from Database
  final doc = await FirebaseFirestore.instance.collection('users').doc(user.uid).get();
  final role = doc.data()?['role'];

  // 4. Route to the correct Dashboard
  if (role == 'teacher') {
    Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => const TeacherDashboard()));
  } else {
    Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => const StudentDashboard()));
  }
}
```
