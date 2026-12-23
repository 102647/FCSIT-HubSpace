import 'package:syncfusion_flutter_pdf/pdf.dart';

import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/print_request.dart';
import '../../providers/print_provider.dart';

class PrintRequestScreen extends StatefulWidget {
  const PrintRequestScreen({super.key});

  @override
  State<PrintRequestScreen> createState() => _PrintRequestScreenState();
}

class _PrintRequestScreenState extends State<PrintRequestScreen> {
  String _colorMode = 'bw'; // 'bw' or 'color'
  int _copies = 1;
  int _pages = 1;
  String? _fileName;
  String? _fileExtension;
  Uint8List? _fileBytes;

  double get _unitPrice => _colorMode == 'color' ? 0.80 : 0.20;
  int _countPdfPages(Uint8List bytes) {
    try {
      final document = PdfDocument(inputBytes: bytes);
      final count = document.pages.count;
      document.dispose();
      return count > 0 ? count : 1;
    } catch (e, st) {
      debugPrint('PDF parse error: $e\n$st');
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('PDF page count error: $e')));
      }
      return 1;
    }
  }

  double get _feeEstimate => _unitPrice * _pages * _copies;

  Future<void> _pickFile() async {
    final files = await FilePicker.pickFiles(
      type: FileType.custom,
      allowedExtensions: const ['pdf', 'docx'],
    );

    if (files.isEmpty) return;
    final file = files.first;
    final bytes = await file.readAsBytes();

    if (bytes.isEmpty) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Could not read file bytes. Please try another file.'),
        ),
      );
      return;
    }

    final isPdf = file.name.toLowerCase().endsWith('.pdf');
    final detectedPages = isPdf ? _countPdfPages(bytes) : 1;

    setState(() {
      _pages = detectedPages;
      _fileName = file.name;
      _fileExtension = file.extension ?? 'pdf';
      _fileBytes = bytes;
    });
  }

  Future<void> _submit() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please log in to submit a print request.'),
        ),
      );
      return;
    }

    if (_fileName == null || _fileBytes == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please select a PDF or DOCX file first.'),
        ),
      );
      return;
    }

    final provider = context.read<PrintProvider>();
    final success = await provider.submitPrintRequest(
      userId: user.uid,
      fileName: _fileName!,
      bytes: _fileBytes!,
      extension: _fileExtension ?? 'pdf',
      colorMode: _colorMode,
      copies: _copies,
      feeEstimate: _feeEstimate,
    );

    if (!mounted) return;
    if (success) {
      setState(() {
        _fileName = null;
        _fileExtension = null;
        _fileBytes = null;
        _copies = 1;
        _colorMode = 'bw';
      });
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Print request submitted!')));
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            provider.errorMessage ?? 'Failed to submit print request.',
          ),
        ),
      );
    }
  }

  Color _statusColor(String status) {
    switch (status) {
      case 'Ready for Collection':
        return Colors.blue;
      case 'Completed':
        return Colors.green;
      case 'Pending':
      default:
        return Colors.orange;
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;
    final printProvider = context.watch<PrintProvider>();

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Printing Service',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'New Print Request',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 12),
                  OutlinedButton.icon(
                    onPressed: printProvider.isLoading ? null : _pickFile,
                    icon: const Icon(Icons.upload_file),
                    label: Text(_fileName ?? 'Select PDF or DOCX'),
                  ),
                  const SizedBox(height: 16),
                  const Text(
                    'Color Mode',
                    style: TextStyle(fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(height: 8),
                  SegmentedButton<String>(
                    segments: const [
                      ButtonSegment(
                        value: 'bw',
                        label: Text('B&W (RM 0.20)'),
                        icon: Icon(Icons.filter_b_and_w),
                      ),
                      ButtonSegment(
                        value: 'color',
                        label: Text('Color (RM 0.80)'),
                        icon: Icon(Icons.color_lens_outlined),
                      ),
                    ],
                    selected: {_colorMode},
                    onSelectionChanged: (selection) {
                      setState(() => _colorMode = selection.first);
                    },
                  ),
                  const SizedBox(height: 16),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'Pages',
                        style: TextStyle(fontWeight: FontWeight.w600),
                      ),
                      Text(
                        _fileName == null
                            ? '—'
                            : '$_pages ${_pages == 1 ? "page" : "pages"}',
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'Copies',
                        style: TextStyle(fontWeight: FontWeight.w600),
                      ),
                      Row(
                        children: [
                          IconButton(
                            onPressed: _copies > 1
                                ? () => setState(() => _copies--)
                                : null,
                            icon: const Icon(Icons.remove_circle_outline),
                          ),
                          Text(
                            '$_copies',
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          IconButton(
                            onPressed: () => setState(() => _copies++),
                            icon: const Icon(Icons.add_circle_outline),
                          ),
                        ],
                      ),
                    ],
                  ),
                  const Divider(height: 24),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'Estimated Fee',
                        style: TextStyle(fontWeight: FontWeight.w600),
                      ),
                      Text(
                        'RM ${_feeEstimate.toStringAsFixed(2)}',
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton.icon(
                      onPressed: printProvider.isLoading ? null : _submit,
                      icon: printProvider.isLoading
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(Icons.print),
                      label: Text(
                        printProvider.isLoading
                            ? 'Submitting...'
                            : 'Submit Print Request',
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 24),
          const Text(
            'My Print Requests',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          if (user == null)
            const Text('Sign in to view your print requests.')
          else
            StreamBuilder<List<PrintRequest>>(
              stream: printProvider.watchUserRequests(user.uid),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(
                    child: Padding(
                      padding: EdgeInsets.all(16),
                      child: CircularProgressIndicator(),
                    ),
                  );
                }

                if (snapshot.hasError) {
                  return const Text(
                    'Unable to load your print requests.',
                    style: TextStyle(color: Colors.red),
                  );
                }

                final requests = snapshot.data ?? [];
                if (requests.isEmpty) {
                  return const Text('You have no print requests yet.');
                }

                return Column(
                  children: requests.map((req) {
                    final color = _statusColor(req.status);
                    return Card(
                      margin: const EdgeInsets.only(bottom: 8),
                      child: ListTile(
                        leading: Icon(Icons.description_outlined, color: color),
                        title: Text(
                          req.fileName,
                          style: const TextStyle(fontWeight: FontWeight.w600),
                        ),
                        subtitle: Text(
                          '${req.copies}x '
                          '${req.colorMode == "color" ? "Color" : "B&W"} '
                          '• RM ${req.feeEstimate.toStringAsFixed(2)}',
                        ),
                        trailing: Chip(
                          label: Text(
                            req.status,
                            style: TextStyle(
                              color: color,
                              fontWeight: FontWeight.w600,
                              fontSize: 12,
                            ),
                          ),
                          backgroundColor: color.withValues(alpha: 0.1),
                          side: BorderSide.none,
                        ),
                      ),
                    );
                  }).toList(),
                );
              },
            ),
        ],
      ),
    );
  }
}
