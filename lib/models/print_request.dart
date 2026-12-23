import 'package:cloud_firestore/cloud_firestore.dart';

class PrintRequest {
  final String id;
  final String userId;
  final String fileName;
  final String fileUrl;
  final String colorMode; // 'bw' or 'color'
  final int copies;
  final double feeEstimate;
  final String status; // 'Pending', 'Ready for Collection', 'Completed'
  final Timestamp? createdAt;

  const PrintRequest({
    required this.id,
    required this.userId,
    required this.fileName,
    required this.fileUrl,
    required this.colorMode,
    required this.copies,
    required this.feeEstimate,
    required this.status,
    this.createdAt,
  });

  factory PrintRequest.fromFirestore(
    DocumentSnapshot<Map<String, dynamic>> doc,
  ) {
    final data = doc.data() ?? const <String, dynamic>{};
    return PrintRequest(
      id: doc.id,
      userId: data['userId'] as String? ?? '',
      fileName: data['fileName'] as String? ?? 'Untitled Document',
      fileUrl: data['fileUrl'] as String? ?? '',
      colorMode: data['colorMode'] as String? ?? 'bw',
      copies: (data['copies'] as num?)?.toInt() ?? 1,
      feeEstimate: (data['feeEstimate'] as num?)?.toDouble() ?? 0.0,
      status: data['status'] as String? ?? 'Pending',
      createdAt: data['createdAt'] as Timestamp?,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'userId': userId,
      'fileName': fileName,
      'fileUrl': fileUrl,
      'colorMode': colorMode,
      'copies': copies,
      'feeEstimate': feeEstimate,
      'status': status,
      'createdAt': createdAt ?? FieldValue.serverTimestamp(),
    };
  }
}

