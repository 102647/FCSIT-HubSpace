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
    await _firestore
        .collection(_collection)
        .doc(docId)
        .update({'status': newStatus});
  }
}


