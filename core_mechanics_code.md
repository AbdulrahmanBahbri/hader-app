# Hader App - Core Mechanics Code

Here are the 3 most important sections of code driving the core logic of the Hader Attendance Application.

---

## 1. The Anti-Cheat GPS Scanner (Student)
**File:** `lib/student/scan_qr_screen.dart`

This code prevents students from scanning the QR code from home. It calculates the physical distance between the student scanning the code and the teacher who generated it, enforcing a 300-meter limit.

```dart
// Location: lib/student/scan_qr_screen.dart (inside _onDetect)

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

// ... if valid, register attendance
await docRef.update({
  'attendedStudents': FieldValue.arrayUnion([
    {
      'uid': user.uid,
      'studentId': userModel.studentId,
      'name': userModel.name,
      'timestamp': DateTime.now().millisecondsSinceEpoch,
    }
  ])
});
```

---

## 2. Lecture QR Generation & GPS Anchoring (Teacher)
**File:** `lib/teacher/lecture_qr_screen.dart`

Executed when a teacher taps "Start Lecture". It grabs their exact GPS coordinates, locks them into Firebase as the anchor point, and generates the active QR code.

```dart
// Location: lib/teacher/lecture_qr_screen.dart (inside _startLecture)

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
```

---

## 3. Building the Dynamic Roster (Teacher Side)
**File:** `lib/teacher/lecture_qr_screen.dart`

When ending the lecture, it doesn't look at a hardcoded list of students. It extracts every student who has *ever* scanned a QR code for this class historically and adds them to a `masterRoster` map to figure out who is absent today.

```dart
// Location: lib/teacher/lecture_qr_screen.dart (inside _endLecture)

// 1. Fetch ALL past lectures for this specific class
final allLecturesSnap = await FirebaseFirestore.instance
    .collection('lectures')
    .where('classId', isEqualTo: widget.classId)
    .get();
    
// 2. Build the master roster dynamically
final Map<String, String> masterRoster = {};
for (final doc in allLecturesSnap.docs) {
  final data = doc.data();
  final attended = List<Map<String, dynamic>>.from(data['attendedStudents'] ?? []);
  
  // 3. Add every unique student name it finds
  for (final s in attended) {
    masterRoster[s['uid'] as String] = s['name'] as String;
  }
}

// ... Then it compares masterRoster with today's attendees to find absentees.
```
