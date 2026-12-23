import 'dart:typed_data';

import 'package:cloud_firestore/cloud_firestore.dart';
// import 'package:firebase_storage/firebase_storage.dart';

import '../models/print_request.dart';

class PrintRepository {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  static const String _collection = 'printRequests';

  Stream<List<PrintRequest>> watchAllRequests() {
    return _firestore
        .collection(_collection)
        .orderBy('createdAt', descending: false)
        .snapshots()
        .map(
          (snapshot) => snapshot.docs
              .map((doc) => PrintRequest.fromFirestore(doc))
              .toList(),
        );
  }

  Stream<List<PrintRequest>> watchUserRequests(String userId) {
    return _firestore
        .collection(_collection)
        .where('userId', isEqualTo: userId)
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map(
          (snapshot) => snapshot.docs
              .map((doc) => PrintRequest.fromFirestore(doc))
              .toList(),
        );
  }

  Future<String> uploadDocument({
    required String userId,
    required String fileName,
    required Uint8List bytes,
    required String extension,
  }) async {
    final timestamp = DateTime.now().millisecondsSinceEpoch;
    return 'firestore://local/${timestamp}_$fileName';
  }

  Future<void> submitRequest(PrintRequest request) async {
    await _firestore.collection(_collection).add(request.toMap());
  }

  Future<void> updateStatus(String docId, String newStatus) async {
    final ref = _firestore.collection(_collection).doc(docId);
    final notification = _firestore.collection('notifications').doc();

    await _firestore.runTransaction<void>((tx) async {
      final snapshot = await tx.get(ref);
      final data = snapshot.data();

      if (data == null) {
        throw Exception('Print request not found.');
      }

      if (data['status'] == newStatus) return;

      tx.update(ref, {'status': newStatus});

      tx.set(notification, {
        'userId': data['userId'],
        'printRequestId': docId,
        'type': 'print_status',
        'title': 'Printing status updated',
        'body':
            "Your printing request for "
            "${data['fileName']} is now $newStatus.",
        'read': false,
        'createdAt': FieldValue.serverTimestamp(),
      });
    });
  }
}
