import 'package:flutter/material.dart';
import 'package:file_picker/file_picker.dart';
import '../services/api_service.dart';

class UploadScreen extends StatefulWidget {
  const UploadScreen({super.key});

  @override
  State<UploadScreen> createState() => _UploadScreenState();
}

class _UploadScreenState extends State<UploadScreen> {
  // ── state ──────────────────────────────────────────────────
  PlatformFile? _pickedFile;
  UploadStatus _status = UploadStatus.idle;
  String _statusMessage = '';
  double _uploadProgress = 0;
  final TextEditingController _folderController = TextEditingController();

  @override
  void dispose() {
    _folderController.dispose();
    super.dispose();
  }

  // ── pick file ──────────────────────────────────────────────
  Future<void> _pickFile() async {
    final result = await FilePicker.platform.pickFiles(
      allowMultiple: false,
      withData: true,   // required on web — gives us bytes instead of a path
      withReadStream: false,
    );

    if (result == null || result.files.isEmpty) return;

    setState(() {
      _pickedFile = result.files.first;
      _status = UploadStatus.idle;
      _statusMessage = '';
      _uploadProgress = 0;
    });
  }

  // ── upload ─────────────────────────────────────────────────
  Future<void> _uploadFile() async {
    if (_pickedFile == null) return;

    final bytes = _pickedFile!.bytes;
    if (bytes == null) {
      setState(() {
        _status = UploadStatus.error;
        _statusMessage = 'Could not read file bytes. Please pick the file again.';
      });
      return;
    }

    setState(() {
      _status = UploadStatus.uploading;
      _statusMessage = 'Uploading…';
      _uploadProgress = 0;
    });

    try {
      final response = await ApiService.uploadFile(
        bytes: bytes,
        fileName: _pickedFile!.name,
        folderName: _folderController.text.trim().isEmpty
            ? null
            : _folderController.text.trim(),
        onProgress: (sent, total) {
          setState(() {
            _uploadProgress = total > 0 ? sent / total : 0;
          });
        },
      );

      setState(() {
        _status = UploadStatus.success;
        _statusMessage = response;
      });
    } catch (e) {
      setState(() {
        _status = UploadStatus.error;
        _statusMessage = e.toString();
      });
    }
  }

  // ── clear ──────────────────────────────────────────────────
  void _clear() {
    _folderController.clear();
    setState(() {
      _pickedFile = null;
      _status = UploadStatus.idle;
      _statusMessage = '';
      _uploadProgress = 0;
    });
  }

  // ── UI helpers ─────────────────────────────────────────────
  Color get _statusColor {
    switch (_status) {
      case UploadStatus.success:
        return const Color(0xFF16a34a);
      case UploadStatus.error:
        return const Color(0xFFdc2626);
      default:
        return const Color(0xFF57606a);
    }
  }

  IconData get _statusIcon {
    switch (_status) {
      case UploadStatus.success:
        return Icons.check_circle_outline_rounded;
      case UploadStatus.error:
        return Icons.error_outline_rounded;
      default:
        return Icons.info_outline_rounded;
    }
  }

  // ── build ──────────────────────────────────────────────────
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Box File Uploader'),
        actions: [
          if (_pickedFile != null)
            IconButton(
              icon: const Icon(Icons.refresh_rounded),
              tooltip: 'Clear',
              onPressed: _clear,
            ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // ── header card ──────────────────────────────────
            _HeaderCard(),

            const SizedBox(height: 24),

            // ── file picker ──────────────────────────────────
            _FilePickerCard(
              pickedFile: _pickedFile,
              onTap: _pickFile,
            ),

            const SizedBox(height: 20),

            // ── folder name field ─────────────────────────────
            TextField(
              controller: _folderController,
              enabled: _status != UploadStatus.uploading,
              decoration: InputDecoration(
                labelText: 'Box folder name (optional)',
                hintText: 'e.g. Lenovo Ticket Test',
                prefixIcon: const Icon(Icons.folder_outlined),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
                filled: true,
                fillColor: const Color(0xFFf7f8fa),
                helperText:
                    'Leave blank to upload directly into the root folder.',
              ),
            ),

            const SizedBox(height: 20),

            // ── upload button ────────────────────────────────
            FilledButton.icon(
              onPressed:
                  (_pickedFile != null && _status != UploadStatus.uploading)
                      ? _uploadFile
                      : null,
              icon: _status == UploadStatus.uploading
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                        color: Colors.white,
                        strokeWidth: 2,
                      ),
                    )
                  : const Icon(Icons.cloud_upload_outlined),
              label: Text(
                _status == UploadStatus.uploading
                    ? 'Uploading…'
                    : 'Upload to Box',
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),

            // ── progress bar ─────────────────────────────────
            if (_status == UploadStatus.uploading) ...[
              const SizedBox(height: 16),
              LinearProgressIndicator(
                value: _uploadProgress > 0 ? _uploadProgress : null,
                backgroundColor: const Color(0xFFe5e7eb),
                color: theme.colorScheme.primary,
                borderRadius: BorderRadius.circular(4),
                minHeight: 6,
              ),
              const SizedBox(height: 6),
              Text(
                _uploadProgress > 0
                    ? '${(_uploadProgress * 100).toStringAsFixed(0)}%'
                    : 'Preparing…',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 12,
                  color: Color(0xFF57606a),
                ),
              ),
            ],

            // ── status message ───────────────────────────────
            if (_statusMessage.isNotEmpty) ...[
              const SizedBox(height: 20),
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: _statusColor.withOpacity(0.08),
                  border: Border.all(color: _statusColor.withOpacity(0.35)),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(_statusIcon, color: _statusColor, size: 20),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        _statusMessage,
                        style: TextStyle(
                          color: _statusColor,
                          fontSize: 14,
                          height: 1.5,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

// ── sub-widgets ─────────────────────────────────────────────────────────────

class _HeaderCard extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: const Color(0xFFf7f8fa),
        border: Border.all(color: const Color(0xFFe5e7eb)),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: const Color(0xFF0061D5).withOpacity(0.1),
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Icon(
              Icons.inventory_2_outlined,
              color: Color(0xFF0061D5),
              size: 24,
            ),
          ),
          const SizedBox(width: 14),
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Upload to Box',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: Color(0xFF1f2328),
                  ),
                ),
                SizedBox(height: 2),
                Text(
                  'Pick a file and send it directly to your Box folder via the backend.',
                  style: TextStyle(
                    fontSize: 13,
                    color: Color(0xFF57606a),
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _FilePickerCard extends StatelessWidget {
  final PlatformFile? pickedFile;
  final VoidCallback onTap;

  const _FilePickerCard({required this.pickedFile, required this.onTap});

  String _formatSize(int? bytes) {
    if (bytes == null) return '';
    if (bytes < 1024) return '${bytes} B';
    if (bytes < 1024 * 1024) return '${(bytes / 1024).toStringAsFixed(1)} KB';
    return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(vertical: 32, horizontal: 20),
        decoration: BoxDecoration(
          color: pickedFile != null
              ? const Color(0xFF0061D5).withOpacity(0.04)
              : const Color(0xFFf7f8fa),
          border: Border.all(
            color: pickedFile != null
                ? const Color(0xFF0061D5).withOpacity(0.5)
                : const Color(0xFFe5e7eb),
            width: 1.5,
          ),
          borderRadius: BorderRadius.circular(12),
        ),
        child: pickedFile == null
            ? const Column(
                children: [
                  Icon(
                    Icons.upload_file_rounded,
                    size: 44,
                    color: Color(0xFF57606a),
                  ),
                  SizedBox(height: 10),
                  Text(
                    'Tap to select a file',
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w500,
                      color: Color(0xFF1f2328),
                    ),
                  ),
                  SizedBox(height: 4),
                  Text(
                    'Any file type is supported',
                    style: TextStyle(
                      fontSize: 13,
                      color: Color(0xFF57606a),
                    ),
                  ),
                ],
              )
            : Row(
                children: [
                  const Icon(
                    Icons.insert_drive_file_rounded,
                    size: 40,
                    color: Color(0xFF0061D5),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          pickedFile!.name,
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            color: Color(0xFF1f2328),
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 3),
                        Text(
                          _formatSize(pickedFile!.size),
                          style: const TextStyle(
                            fontSize: 12,
                            color: Color(0xFF57606a),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const Icon(
                    Icons.swap_horiz_rounded,
                    color: Color(0xFF57606a),
                    size: 20,
                  ),
                ],
              ),
      ),
    );
  }
}

enum UploadStatus { idle, uploading, success, error }
