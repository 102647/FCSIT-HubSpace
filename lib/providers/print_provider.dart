import 'package:flutter/foundation.dart';

import '../models/print_request.dart';
import '../repositories/print_repository.dart';

class PrintProvider extends ChangeNotifier {
  final PrintRepository _repository;

  PrintProvider({PrintRepository? repository})
    : _repository = repository ?? PrintRepository();

  bool _isLoading = false;
  String? _errorMessage;

  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  Stream<List<PrintRequest>> watchAllRequests() =>
      _repository.watchAllRequests();

  Stream<List<PrintRequest>> watchUserRequests(String userId) =>
      _repository.watchUserRequests(userId);

  Future<bool> submitPrintRequest({
    required String userId,
    required String fileName,
    required Uint8List bytes,
    required String extension,
    required String colorMode,
    required int copies,
    required double feeEstimate,
  }) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final fileUrl = await _repository.uploadDocument(
        userId: userId,
        fileName: fileName,
        bytes: bytes,
        extension: extension,
      );

      final request = PrintRequest(
        id: '',
        userId: userId,
        fileName: fileName,
        fileUrl: fileUrl,
        colorMode: colorMode,
        copies: copies,
        feeEstimate: feeEstimate,
        status: 'Pending',
      );

      await _repository.submitRequest(request);
      _isLoading = false;
      notifyListeners();
      return true;
    } catch (e) {
      _isLoading = false;
      _errorMessage = e.toString();
      notifyListeners();
      return false;
    }
  }

  Future<bool> updateStatus(String docId, String newStatus) async {
    _errorMessage = null;
    try {
      await _repository.updateStatus(docId, newStatus);
      return true;
    } catch (e) {
      _errorMessage = e.toString();
      notifyListeners();
      return false;
    }
  }

  void clearError() {
    _errorMessage = null;
    notifyListeners();
  }
}
