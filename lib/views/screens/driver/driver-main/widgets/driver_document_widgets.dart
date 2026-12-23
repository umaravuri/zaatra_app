import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../../../core/constants/app_colors.dart';
import '../../../../../services/api_service.dart';

const int kDriverMaxDocSizeBytes = 3 * 1024 * 1024; // 3 MB strict limit

/// Resolves a relative server path against [ApiService.baseUrl].
String? resolveDriverAssetUrl(String? rawUrl) {
  if (rawUrl == null || rawUrl.trim().isEmpty) return null;
  final clean = rawUrl.trim();
  if (clean.startsWith('http')) return clean;
  final host = ApiService.baseUrl.replaceAll('/api', '');
  return '$host${clean.startsWith('/') ? clean : '/$clean'}';
}

String formatDriverFileBytes(int bytes) {
  if (bytes > 1024 * 1024) {
    return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
  }
  return '${(bytes / 1024).toStringAsFixed(1)} KB';
}

/// Interactive upload tile used in Driver Profile Edit modals.
class DriverDocumentUploadBox extends StatelessWidget {
  const DriverDocumentUploadBox({
    super.key,
    required this.title,
    required this.subtitle,
    required this.fileName,
    required this.onPick,
    this.onView,
  });

  final String title;
  final String subtitle;
  final String? fileName;
  final VoidCallback onPick;
  final VoidCallback? onView;

  @override
  Widget build(BuildContext context) {
    final hasSelection = fileName != null;
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.grey.shade50,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: hasSelection ? AppColors.primary : Colors.grey.shade300,
        ),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: hasSelection
                  ? AppColors.primary.withValues(alpha: 0.1)
                  : Colors.grey.shade200,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(
              hasSelection ? Icons.check_circle_rounded : Icons.upload_file_rounded,
              color: hasSelection ? AppColors.primary : AppColors.textSecondary,
              size: 22,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontWeight: FontWeight.w600,
                    fontSize: 13,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  hasSelection ? 'Selected: $fileName' : subtitle,
                  style: TextStyle(
                    fontSize: 11,
                    color: hasSelection ? AppColors.primary : AppColors.textSecondary,
                    fontWeight: hasSelection ? FontWeight.w500 : FontWeight.normal,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
          if (onView != null)
            TextButton(
              onPressed: onView,
              style: TextButton.styleFrom(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                minimumSize: Size.zero,
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
              child: const Text(
                'View',
                style: TextStyle(
                  color: Color(0xFF2E7D32),
                  fontWeight: FontWeight.bold,
                  fontSize: 12,
                ),
              ),
            ),
          TextButton(
            onPressed: onPick,
            style: TextButton.styleFrom(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              minimumSize: Size.zero,
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            ),
            child: Text(
              hasSelection ? 'Change' : 'Upload',
              style: const TextStyle(
                color: AppColors.primary,
                fontWeight: FontWeight.bold,
                fontSize: 12,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Read-only document row shown in View mode inside Vehicle/License modals.
class DriverUploadedDocumentRow extends StatelessWidget {
  const DriverUploadedDocumentRow({
    super.key,
    required this.title,
    this.url,
    this.localFile,
  });

  final String title;
  final String? url;
  final dynamic localFile;

  @override
  Widget build(BuildContext context) {
    final hasDoc = localFile != null || (url != null && url!.trim().isNotEmpty);
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: Colors.grey.shade50,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: hasDoc
              ? AppColors.primary.withValues(alpha: 0.4)
              : Colors.grey.shade300,
        ),
      ),
      child: Row(
        children: [
          Icon(
            hasDoc ? Icons.description_rounded : Icons.description_outlined,
            color: hasDoc ? AppColors.primary : AppColors.textMuted,
            size: 20,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textPrimary,
                  ),
                ),
                Text(
                  hasDoc ? 'Uploaded' : 'Not uploaded',
                  style: TextStyle(
                    fontSize: 11,
                    color: hasDoc ? const Color(0xFF2E7D32) : AppColors.textSecondary,
                    fontWeight: hasDoc ? FontWeight.w600 : FontWeight.normal,
                  ),
                ),
              ],
            ),
          ),
          if (hasDoc)
            TextButton.icon(
              onPressed: () => showDriverDocumentPreviewDialog(
                context,
                title,
                url: url,
                localFile: localFile,
              ),
              icon: const Icon(Icons.visibility_rounded, size: 16, color: AppColors.primary),
              label: const Text(
                'View',
                style: TextStyle(
                  color: AppColors.primary,
                  fontWeight: FontWeight.bold,
                  fontSize: 12,
                ),
              ),
              style: TextButton.styleFrom(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                minimumSize: Size.zero,
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
            ),
        ],
      ),
    );
  }
}

void _showFileSizeExceededError(BuildContext context) {
  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(
      content: const Row(
        children: [
          Icon(Icons.error_outline_rounded, color: Colors.white, size: 20),
          SizedBox(width: 8),
          Expanded(
            child: Text(
              'Selected file exceeds 3 MB limit. Please select a smaller file.',
              style: TextStyle(fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
      backgroundColor: Colors.redAccent.shade700,
      duration: const Duration(seconds: 4),
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
    ),
  );
}

/// Shows a bottom sheet to capture a photo, pick from gallery, or pick a PDF (max 3 MB).
void showDriverDocumentSourcePicker({
  required BuildContext context,
  required ImagePicker imagePicker,
  required String title,
  required void Function(dynamic fileObject, String fileName, String fileSize) onSelected,
}) {
  Future<void> pickImage(ImageSource source, String errorLabel) async {
    try {
      final XFile? img = await imagePicker.pickImage(source: source, imageQuality: 85);
      if (img == null) return;
      final length = await img.length();
      if (length > kDriverMaxDocSizeBytes) {
        if (context.mounted) _showFileSizeExceededError(context);
        return;
      }
      onSelected(img, img.name, formatDriverFileBytes(length));
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('$errorLabel error: $e'), backgroundColor: Colors.redAccent),
        );
      }
    }
  }

  Future<void> pickPdf() async {
    try {
      final FilePickerResult? result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: const ['pdf'],
        allowMultiple: false,
        withData: kIsWeb,
      );
      if (result == null || result.files.isEmpty) return;
      final file = result.files.first;
      if (file.size > kDriverMaxDocSizeBytes) {
        if (context.mounted) _showFileSizeExceededError(context);
        return;
      }
      onSelected(file, file.name, formatDriverFileBytes(file.size));
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('PDF error: $e'), backgroundColor: Colors.redAccent),
        );
      }
    }
  }

  Widget sourceTile({
    required IconData icon,
    required String label,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    return ListTile(
      leading: Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: AppColors.primary.withAlpha(25),
          shape: BoxShape.circle,
        ),
        child: Icon(icon, color: AppColors.primary),
      ),
      title: Text(label, style: const TextStyle(fontWeight: FontWeight.w600)),
      subtitle: Text(subtitle),
      onTap: onTap,
    );
  }

  showModalBottomSheet(
    context: context,
    backgroundColor: Colors.white,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (ctx) => SafeArea(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 44,
                height: 5,
                decoration: BoxDecoration(
                  color: Colors.grey.shade300,
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
            ),
            const SizedBox(height: 16),
            Text(
              title,
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 4),
            const Text(
              'Upload image (JPG, PNG) or PDF document (Max: 3 MB)',
              style: TextStyle(fontSize: 13, color: AppColors.textSecondary),
            ),
            const SizedBox(height: 16),
            sourceTile(
              icon: Icons.camera_alt_rounded,
              label: 'Take Photo (Camera)',
              subtitle: 'Capture with your camera',
              onTap: () {
                Navigator.pop(ctx);
                pickImage(ImageSource.camera, 'Camera');
              },
            ),
            sourceTile(
              icon: Icons.photo_library_rounded,
              label: 'Choose Image (Gallery)',
              subtitle: 'Select a JPG or PNG from device',
              onTap: () {
                Navigator.pop(ctx);
                pickImage(ImageSource.gallery, 'Gallery');
              },
            ),
            sourceTile(
              icon: Icons.picture_as_pdf_rounded,
              label: 'Select PDF Document',
              subtitle: 'Browse for a PDF document',
              onTap: () {
                Navigator.pop(ctx);
                pickPdf();
              },
            ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    ),
  );
}

/// Shows an image preview dialog or launches remote PDFs externally.
Future<void> showDriverDocumentPreviewDialog(
  BuildContext context,
  String title, {
  String? url,
  dynamic localFile,
}) async {
  final resolvedUrl = resolveDriverAssetUrl(url);

  Uint8List? localBytes;
  String? fileName;
  if (localFile != null) {
    try {
      if (localFile is XFile) {
        fileName = localFile.name;
        localBytes = await localFile.readAsBytes();
      } else if (localFile is PlatformFile) {
        fileName = localFile.name;
        localBytes = localFile.bytes;
      }
    } catch (_) {}
  }

  final isLocalPdf = fileName != null && fileName.toLowerCase().endsWith('.pdf');
  final isRemotePdf =
      localFile == null && resolvedUrl != null && resolvedUrl.toLowerCase().contains('.pdf');

  if (isRemotePdf) {
    final uri = Uri.tryParse(resolvedUrl);
    if (uri != null) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
      return;
    }
  }

  if (!context.mounted) return;
  showDialog(
    context: context,
    builder: (ctx) => Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      insetPadding: const EdgeInsets.all(20),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 8, 10),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    title,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: AppColors.textPrimary,
                    ),
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.close_rounded, color: AppColors.textSecondary),
                  onPressed: () => Navigator.pop(ctx),
                ),
              ],
            ),
          ),
          const Divider(height: 1),
          Container(
            constraints: const BoxConstraints(maxHeight: 420),
            padding: const EdgeInsets.all(16),
            child: isLocalPdf
                ? Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.picture_as_pdf_rounded,
                          size: 52,
                          color: AppColors.primary,
                        ),
                        const SizedBox(height: 12),
                        Text(
                          fileName ?? 'PDF document',
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontWeight: FontWeight.w600,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 6),
                        const Text(
                          'Save changes to upload and preview this PDF.',
                          textAlign: TextAlign.center,
                          style: TextStyle(color: AppColors.textSecondary, fontSize: 13),
                        ),
                      ],
                    ),
                  )
                : localBytes != null
                    ? InteractiveViewer(
                        child: Image.memory(localBytes, fit: BoxFit.contain),
                      )
                    : (resolvedUrl != null
                        ? InteractiveViewer(
                            child: Image.network(
                              resolvedUrl,
                              fit: BoxFit.contain,
                              loadingBuilder: (_, child, progress) {
                                if (progress == null) return child;
                                return const SizedBox(
                                  height: 180,
                                  child: Center(
                                    child: CircularProgressIndicator(color: AppColors.primary),
                                  ),
                                );
                              },
                              errorBuilder: (_, __, ___) => const Padding(
                                padding: EdgeInsets.all(24),
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(
                                      Icons.broken_image_outlined,
                                      size: 48,
                                      color: AppColors.textMuted,
                                    ),
                                    SizedBox(height: 10),
                                    Text(
                                      'Could not load document preview.',
                                      style: TextStyle(color: AppColors.textSecondary),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          )
                        : const Padding(
                            padding: EdgeInsets.all(24),
                            child: Text('No document preview available.'),
                          )),
          ),
        ],
      ),
    ),
  );
}
