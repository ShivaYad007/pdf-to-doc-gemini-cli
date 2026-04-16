import 'dart:io';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:percent_indicator/linear_percent_indicator.dart';
import 'package:share_plus/share_plus.dart';
import '../../../core/constants.dart';
import '../../../core/theme.dart';
import '../../../widgets/privacy_shield.dart';
import 'conversion_provider.dart';

class ConversionScreen extends ConsumerWidget {
  const ConversionScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(conversionProvider);
    final notifier = ref.read(conversionProvider.notifier);

    return Scaffold(
      backgroundColor: AppTheme.backgroundLight,
      appBar: AppBar(
        title: const Text(
          AppConstants.appTitle,
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: () => notifier.reset(),
          ),
        ],
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const PrivacyShield().animate().fadeIn(duration: 600.ms).slideY(begin: -0.2),
              const SizedBox(height: 32),
              
              if (state.status == ConversionStatus.idle)
                _buildUploadSection(context, ref)
              else if (state.status == ConversionStatus.success)
                _buildSuccessSection(context, state, notifier)
              else if (state.status == ConversionStatus.error)
                _buildErrorSection(context, state, notifier)
              else
                _buildProgressSection(context, state, notifier),
                
              const SizedBox(height: 32),
              _buildLimitNotice(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildUploadSection(BuildContext context, WidgetRef ref) {
    return Column(
      children: [
        GestureDetector(
          onTap: () => _pickFile(context, ref),
          child: Container(
            height: 250,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(24),
              border: Border.all(
                color: AppTheme.primaryBlue.withValues(alpha: 0.3),
                width: 2,
                style: BorderStyle.solid,
              ),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(
                  Icons.cloud_upload_outlined,
                  size: 64,
                  color: AppTheme.primaryBlue,
                ).animate(onPlay: (controller) => controller.repeat())
                  .shimmer(duration: 2.seconds),
                const SizedBox(height: 16),
                const Text(
                  'Select PDF File',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Tap to browse your documents',
                  style: TextStyle(color: Colors.grey.shade600),
                ),
              ],
            ),
          ),
        ).animate().scale(delay: 200.ms),
        const SizedBox(height: 24),
        if (ref.read(conversionProvider).sourceFile != null)
          _buildFilePreview(ref),
      ],
    );
  }

  Widget _buildFilePreview(WidgetRef ref) {
    final file = ref.read(conversionProvider).sourceFile!;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        children: [
          Row(
            children: [
              const Icon(Icons.picture_as_pdf, color: Colors.red),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  file.path.split('/').last,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
              ),
              IconButton(
                icon: const Icon(Icons.close),
                onPressed: () => ref.read(conversionProvider.notifier).reset(),
              ),
            ],
          ),
          const SizedBox(height: 16),
          ElevatedButton(
            onPressed: () => ref.read(conversionProvider.notifier).startConversion(),
            child: const Text('Convert to Word'),
          ),
        ],
      ),
    ).animate().fadeIn().slideY(begin: 0.1);
  }

  Widget _buildProgressSection(BuildContext context, ConversionState state, ConversionNotifier notifier) {
    String statusText = state.status == ConversionStatus.uploading 
        ? 'Uploading file...' 
        : 'Converting to Word...';

    return Container(
      padding: const EdgeInsets.all(32),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
      ),
      child: Column(
        children: [
          const SizedBox(
            height: 120,
            width: 120,
            child: CircularProgressIndicator(strokeWidth: 8),
          ).animate(onPlay: (c) => c.repeat()).rotate(duration: 3.seconds),
          const SizedBox(height: 32),
          Text(
            statusText,
            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 16),
          LinearPercentIndicator(
            lineHeight: 12.0,
            percent: state.progress,
            backgroundColor: Colors.grey.shade200,
            progressColor: AppTheme.primaryBlue,
            barRadius: const Radius.circular(6),
            animation: true,
            animateFromLastPercent: true,
          ),
          const SizedBox(height: 8),
          Text('${(state.progress * 100).toInt()}%'),
          const SizedBox(height: 32),
          TextButton(
            onPressed: () => notifier.cancelConversion(),
            child: const Text('Cancel', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
  }

  Widget _buildSuccessSection(BuildContext context, ConversionState state, ConversionNotifier notifier) {
    return Container(
      padding: const EdgeInsets.all(32),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
      ),
      child: Column(
        children: [
          const Icon(Icons.check_circle_outline, color: Colors.green, size: 80)
              .animate().scale(duration: 500.ms, curve: Curves.elasticOut),
          const SizedBox(height: 24),
          const Text(
            'Conversion Complete!',
            style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          Text(
            'Your Word document is ready.',
            style: TextStyle(color: Colors.grey.shade600),
          ),
          const SizedBox(height: 32),
          ElevatedButton.icon(
            onPressed: () => _shareFile(state.resultFile!),
            icon: const Icon(Icons.download),
            label: const Text('Download & Share'),
            style: ElevatedButton.styleFrom(backgroundColor: Colors.green),
          ),
          const SizedBox(height: 16),
          OutlinedButton(
            onPressed: () => notifier.reset(),
            style: OutlinedButton.styleFrom(
              minimumSize: const Size(double.infinity, 56),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            ),
            child: const Text('Convert Another File'),
          ),
        ],
      ),
    );
  }

  Widget _buildErrorSection(BuildContext context, ConversionState state, ConversionNotifier notifier) {
    return Container(
      padding: const EdgeInsets.all(32),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
      ),
      child: Column(
        children: [
          const Icon(Icons.error_outline, color: Colors.red, size: 80),
          const SizedBox(height: 24),
          const Text(
            'Oops! Something went wrong',
            style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 16),
          Text(
            state.errorMessage ?? 'An unknown error occurred.',
            textAlign: TextAlign.center,
            style: TextStyle(color: Colors.grey.shade700),
          ),
          const SizedBox(height: 32),
          ElevatedButton(
            onPressed: () => notifier.reset(),
            child: const Text('Try Again'),
          ),
        ],
      ),
    );
  }

  Widget _buildLimitNotice() {
    return Container(
      padding: const EdgeInsets.all(16),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.info_outline, size: 16, color: Colors.grey.shade600),
          const SizedBox(width: 8),
          Text(
            'Maximum limit: ${AppConstants.maxFileSizeMB.toInt()} MB per file',
            style: TextStyle(color: Colors.grey.shade600, fontSize: 13),
          ),
        ],
      ),
    );
  }

  Future<void> _pickFile(BuildContext context, WidgetRef ref) async {
    final result = await FilePicker.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['pdf'],
    );

    if (result != null && result.files.single.path != null) {
      final file = File(result.files.single.path!);
      final size = await file.length();
      
      if (size > AppConstants.maxFileSizeBytes) {
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('File too large. Maximum limit is ${AppConstants.maxFileSizeMB.toInt()} MB.'),
              backgroundColor: Colors.red,
            ),
          );
        }
        return;
      }
      
      ref.read(conversionProvider.notifier).setSourceFile(file);
    }
  }

  Future<void> _shareFile(File file) async {
    final String fileName = file.path.split('/').last;
    await Share.shareXFiles([XFile(file.path)], text: 'Converted Word Document: $fileName');
  }
}
