import 'package:cloud_firestore/cloud_firestore.dart';

class LectureModel {
  final String id;
  final String classId; // The ID of the parent class
  final DateTime startTime;
  final DateTime? endTime;
  final bool isActive;
  final List<String> attendedStudentIds;

  LectureModel({
    required this.id,
    required this.classId,
    required this.startTime,
    this.endTime,
    required this.isActive,
    required this.attendedStudentIds,
  });

  factory LectureModel.fromMap(Map<String, dynamic> data, String id) {
    return LectureModel(
      id: id,
      classId: data['classId'] ?? '',
      startTime: (data['startTime'] as Timestamp).toDate(),
      endTime: data['endTime'] != null ? (data['endTime'] as Timestamp).toDate() : null,
      isActive: data['isActive'] ?? false,
      attendedStudentIds: List<String>.from(data['attendedStudentIds'] ?? []),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'classId': classId,
      'startTime': Timestamp.fromDate(startTime),
      'endTime': endTime != null ? Timestamp.fromDate(endTime!) : null,
      'isActive': isActive,
      'attendedStudentIds': attendedStudentIds,
    };
  }
}
