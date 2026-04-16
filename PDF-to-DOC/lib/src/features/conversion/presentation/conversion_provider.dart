import 'dart:io';
import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path_provider/path_provider.dart';
import '../../../services/conversion_service.dart';

enum ConversionStatus { idle, selecting, uploading, converting, success, error }

class ConversionState {
  final ConversionStatus status;
  final double progress;
  final File? sourceFile;
  final File? resultFile;
  final String? errorMessage;
  final CancelToken? cancelToken;

  ConversionState({
    this.status = ConversionStatus.idle,
    this.progress = 0.0,
    this.sourceFile,
    this.resultFile,
    this.errorMessage,
    this.cancelToken,
  });

  ConversionState copyWith({
    ConversionStatus? status,
    double? progress,
    File? sourceFile,
    File? resultFile,
    String? errorMessage,
    CancelToken? cancelToken,
    bool clearCancelToken = false,
  }) {
    return ConversionState(
      status: status ?? this.status,
      progress: progress ?? this.progress,
      sourceFile: sourceFile ?? this.sourceFile,
      resultFile: resultFile ?? this.resultFile,
      errorMessage: errorMessage ?? this.errorMessage,
      cancelToken: clearCancelToken ? null : (cancelToken ?? this.cancelToken),
    );
  }
}

class ConversionNotifier extends StateNotifier<ConversionState> {
  final ConversionService _service;

  ConversionNotifier(this._service) : super(ConversionState());

  void setSourceFile(File file) {
    state = state.copyWith(
      sourceFile: file,
      status: ConversionStatus.idle,
      progress: 0.0,
      errorMessage: null,
      resultFile: null,
    );
  }

  Future<void> startConversion() async {
    if (state.sourceFile == null) return;

    final cancelToken = CancelToken();
    state = state.copyWith(
      status: ConversionStatus.uploading,
      progress: 0.0,
      cancelToken: cancelToken,
      errorMessage: null,
    );

    try {
      final tempDir = await getTemporaryDirectory();
      final resultFile = await _service.convertPdfToDoc(
        pdfFile: state.sourceFile!,
        savePath: tempDir.path,
        onProgress: (progress) {
          state = state.copyWith(
            progress: progress,
            status: progress < 0.5 ? ConversionStatus.uploading : ConversionStatus.converting,
          );
        },
        cancelToken: cancelToken,
      );

      if (resultFile != null) {
        state = state.copyWith(
          status: ConversionStatus.success,
          progress: 1.0,
          resultFile: resultFile,
        );
      } else {
        state = state.copyWith(
          status: ConversionStatus.error,
          errorMessage: 'Conversion failed. Please try again.',
        );
      }
    } catch (e) {
      state = state.copyWith(
        status: ConversionStatus.error,
        errorMessage: e.toString(),
      );
    } finally {
      state = state.copyWith(clearCancelToken: true);
    }
  }

  void cancelConversion() {
    state.cancelToken?.cancel('User cancelled conversion');
    state = state.copyWith(
      status: ConversionStatus.idle,
      progress: 0.0,
      clearCancelToken: true,
    );
  }

  void reset() {
    state = ConversionState();
  }
}

final conversionServiceProvider = Provider((ref) => ConversionService());

final conversionProvider = StateNotifierProvider<ConversionNotifier, ConversionState>((ref) {
  return ConversionNotifier(ref.watch(conversionServiceProvider));
});
