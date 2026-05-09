import 'package:cloud_firestore/cloud_firestore.dart';

class ClassModel {
  final String id;
  final String teacherId;
  final String className;
  final List<String> scheduledDays;
  final DateTime createdAt;

  ClassModel({
    required this.id,
    required this.teacherId,
    required this.className,
    required this.scheduledDays,
    required this.createdAt,
  });

  factory ClassModel.fromMap(Map<String, dynamic> data, String id) {
    return ClassModel(
      id: id,
      teacherId: data['teacherId'] ?? '',
      className: data['className'] ?? '',
      scheduledDays: List<String>.from(data['scheduledDays'] ?? []),
      createdAt: (data['createdAt'] as Timestamp).toDate(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'teacherId': teacherId,
      'className': className,
      'scheduledDays': scheduledDays,
      'createdAt': Timestamp.fromDate(createdAt),
    };
  }
}
