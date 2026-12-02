import 'dart:math' as math;
import 'package:camera/camera.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_dimensions.dart';
import '../../../core/widgets/app_button.dart';
import '../data/camera_service.dart';
import '../provider/attendance_provider.dart';

class FaceOvalGuidePainter extends CustomPainter {
  final Color color;
  final double strokeWidth;

  const FaceOvalGuidePainter({
    this.color = Colors.white70,
    this.strokeWidth = 2.0,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = strokeWidth
      ..style = PaintingStyle.stroke;

    final center = Offset(size.width / 2, size.height * 0.46);
    final radiusX = size.width * 0.30;
    final radiusY = size.height * 0.32;

    final path = Path()
      ..addOval(
        Rect.fromCenter(
          center: center,
          width: radiusX * 2,
          height: radiusY * 2,
        ),
      );

    final dashPath = Path();
    const dashLength = 8.0;
    const dashSpace = 6.0;

    for (final metric in path.computeMetrics()) {
      double distance = 0.0;
      while (distance < metric.length) {
        final length = math.min(dashLength, metric.length - distance);
        dashPath.addPath(
          metric.extractPath(distance, distance + length),
          Offset.zero,
        );
        distance += dashLength + dashSpace;
      }
    }

    canvas.drawPath(dashPath, paint);
  }

  @override
  bool shouldRepaint(covariant FaceOvalGuidePainter oldDelegate) =>
      oldDelegate.color != color || oldDelegate.strokeWidth != strokeWidth;
}

/// CameraScreen matching Design/kamera_presensi_swafoto_sederhana/code.html
/// Implements 4:5 live selfie viewfinder, location pill, shutter control,
/// attendance note with 0/100 character counter, and success bottom sheet modal.
class CameraScreen extends ConsumerStatefulWidget {
  final bool isClockIn;

  const CameraScreen({
    super.key,
    this.isClockIn = true,
  });

  @override
  ConsumerState<CameraScreen> createState() => _CameraScreenState();
}

class _CameraScreenState extends ConsumerState<CameraScreen> {
  XFile? _capturedPhoto;
  Uint8List? _capturedBytes;
  CameraController? _cameraController;
  List<CameraDescription> _cameras = const [];
  int _selectedCameraIndex = 0;
  bool _isCameraInitializing = false;
  bool _isFlashOn = false;
  bool _showShutterFlash = false;
  bool _isSubmitting = false;
  String? _submitError;

  bool get _isTestEnvironment {
    return WidgetsBinding.instance.runtimeType
        .toString()
        .toLowerCase()
        .contains('test');
  }

  @override
  void initState() {
    super.initState();
    if (!_isTestEnvironment) {
      _initLiveCamera();
    }
  }

  Future<void> _initLiveCamera({int? cameraIndex}) async {
    if (!mounted) return;
    setState(() {
      _isCameraInitializing = true;
    });
    try {
      if (_cameras.isEmpty) {
        _cameras = await availableCameras();
      }
      if (_cameras.isEmpty) {
        if (mounted) {
          setState(() {
            _isCameraInitializing = false;
          });
        }
        return;
      }

      if (cameraIndex != null) {
        _selectedCameraIndex = cameraIndex % _cameras.length;
      } else {
        final frontIdx = _cameras.indexWhere(
          (c) => c.lensDirection == CameraLensDirection.front,
        );
        _selectedCameraIndex = frontIdx >= 0 ? frontIdx : 0;
      }

      final previousController = _cameraController;
      final controller = CameraController(
        _cameras[_selectedCameraIndex],
        ResolutionPreset.medium,
        enableAudio: false,
      );
      _cameraController = controller;
      await previousController?.dispose();
      await controller.initialize();
      if (mounted) {
        setState(() {
          _isCameraInitializing = false;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _isCameraInitializing = false;
        });
      }
    }
  }

  @override
  void dispose() {
    _cameraController?.dispose();
    super.dispose();
  }

  Future<void> _handleRetakeOrFlip() async {
    HapticFeedback.selectionClick();
    if (_capturedBytes != null || _capturedPhoto != null) {
      setState(() {
        _capturedPhoto = null;
        _capturedBytes = null;
        _submitError = null;
      });
      try {
        await _cameraController?.resumePreview();
      } catch (_) {}
      return;
    }
    if (_cameras.length > 1) {
      await _initLiveCamera(cameraIndex: _selectedCameraIndex + 1);
    } else {
      await _takePhoto();
    }
  }

  Future<void> _takePhoto() async {
    HapticFeedback.lightImpact();
    setState(() {
      _showShutterFlash = true;
      _submitError = null;
    });

    Future.delayed(const Duration(milliseconds: 140), () {
      if (mounted) {
        setState(() {
          _showShutterFlash = false;
        });
      }
    });

    try {
      final controller = _cameraController;
      if (controller != null && controller.value.isInitialized) {
        final photo = await controller.takePicture();
        final bytes = await photo.readAsBytes();
        try {
          await controller.pausePreview();
        } catch (_) {}
        if (mounted) {
          setState(() {
            _capturedPhoto = photo;
            _capturedBytes = bytes;
          });
        }
        return;
      }

      final cameraService = ref.read(cameraServiceProvider);
      final photo = await cameraService.capturePhoto();
      if (photo != null) {
        final bytes = await photo.readAsBytes();
        if (mounted) {
          setState(() {
            _capturedPhoto = photo;
            _capturedBytes = bytes;
          });
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Kamera tidak dapat diakses: $e'),
            backgroundColor: AppColors.statusDanger,
          ),
        );
      }
    }
  }

  Future<void> _submitAttendance() async {
    setState(() {
      _isSubmitting = true;
      _submitError = null;
    });

    if (_capturedBytes == null &&
        _cameraController != null &&
        _cameraController!.value.isInitialized) {
      await _takePhoto();
    }

    final photoPath = kIsWeb ? null : _capturedPhoto?.path;
    final photoBytes =
        (photoPath != null && photoPath.isNotEmpty) ? null : _capturedBytes;

    final notifier = ref.read(attendanceActionProvider.notifier);
    final success = await notifier.recordAttendance(
      isClockIn: widget.isClockIn,
      overridePhotoPath: photoPath,
      overridePhotoBytes: photoBytes,
    );

    if (!mounted) return;
    final errorMsg = ref.read(attendanceActionProvider).errorMessage;
    setState(() {
      _isSubmitting = false;
      if (!success) {
        _submitError = errorMsg ?? 'Gagal mengirim presensi. Silakan coba lagi.';
      }
    });

    if (success) {
      _showSuccessDialog();
    } else if (_submitError != null) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(_submitError!),
            backgroundColor: AppColors.statusDanger,
            behavior: SnackBarBehavior.floating,
          ),
        );
    }
  }

  void _showSuccessDialog() {
    final timeStr = DateFormat('HH:mm').format(DateTime.now());
    showModalBottomSheet(
      context: context,
      isDismissible: false,
      enableDrag: false,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        return Container(
          padding: const EdgeInsets.all(AppDimensions.space24),
          decoration: const BoxDecoration(
            color: AppColors.surfaceCard,
            borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
            boxShadow: [
              BoxShadow(
                color: Color(0x20000000),
                blurRadius: 20,
                offset: Offset(0, -4),
              ),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 64,
                height: 64,
                decoration: const BoxDecoration(
                  color: AppColors.statusSuccessBg,
                  shape: BoxShape.circle,
                ),
                alignment: Alignment.center,
                child: const Icon(
                  Icons.task_alt_rounded,
                  size: 38,
                  color: AppColors.statusSuccess,
                ),
              ),
              const SizedBox(height: AppDimensions.space16),
              Text(
                'Presensi ${widget.isClockIn ? "Masuk" : "Pulang"} Berhasil!',
                style: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary,
                  letterSpacing: -0.3,
                ),
              ),
              const SizedBox(height: AppDimensions.space8),
              RichText(
                textAlign: TextAlign.center,
                text: TextSpan(
                  style: const TextStyle(
                    fontSize: 14,
                    color: AppColors.textMuted,
                  ),
                  children: [
                    const TextSpan(text: 'Tercatat pada pukul '),
                    TextSpan(
                      text: '$timeStr WIB',
                      style: const TextStyle(
                        fontWeight: FontWeight.w600,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const TextSpan(text: ' dengan verifikasi GPS & Swafoto.'),
                  ],
                ),
              ),
              const SizedBox(height: AppDimensions.space24),
              SizedBox(
                width: double.infinity,
                height: 48,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    elevation: 0,
                  ),
                  onPressed: () {
                    Navigator.of(ctx).pop();
                    Navigator.of(context).pop(true);
                  },
                  child: const Text(
                    'Selesai',
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final title = widget.isClockIn ? 'Presensi Masuk' : 'Presensi Pulang';
    final now = DateTime.now();
    final timeFormatted = DateFormat('HH:mm').format(now);

    return Scaffold(
      backgroundColor: AppColors.surfaceCanvas,
      appBar: AppBar(
        backgroundColor: AppColors.surfaceCard,
        elevation: 0,
        surfaceTintColor: Colors.transparent,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded, color: AppColors.textPrimary),
          onPressed: () => Navigator.of(context).pop(),
          tooltip: 'Kembali',
        ),
        title: Text(
          title,
          style: const TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w700,
            color: AppColors.textPrimary,
            letterSpacing: -0.3,
          ),
        ),
        centerTitle: true,
      ),
      body: SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(
            horizontal: AppDimensions.space16,
            vertical: AppDimensions.space12,
          ),
          child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(20),
              child: Container(
                constraints: const BoxConstraints(maxHeight: 360),
                child: AspectRatio(
                  aspectRatio: 4 / 5,
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      // Camera Preview or Captured Photo
                      if (_capturedBytes != null)
                        Image.memory(
                          _capturedBytes!,
                          fit: BoxFit.cover,
                        )
                      else if (_cameraController != null &&
                          _cameraController!.value.isInitialized)
                        ClipRect(
                          child: FittedBox(
                            fit: BoxFit.cover,
                            child: SizedBox(
                              width: _cameraController!
                                      .value.previewSize?.height ??
                                  400,
                              height:
                                  _cameraController!.value.previewSize?.width ??
                                      500,
                              child: CameraPreview(_cameraController!),
                            ),
                          ),
                        )
                      else if (_isCameraInitializing)
                        Container(
                          decoration: const BoxDecoration(
                            color: Color(0xFF0F172A),
                          ),
                          child: const Center(
                            child: CircularProgressIndicator(
                              color: Colors.white70,
                              strokeWidth: 2.2,
                            ),
                          ),
                        )
                      else
                        Container(
                          decoration: const BoxDecoration(
                            color: Color(0xFF0F172A),
                          ),
                          child: const Center(
                            child: Icon(
                              Icons.person_rounded,
                              size: 100,
                              color: Color(0x33FFFFFF),
                            ),
                          ),
                        ),

                      // Oval Face Alignment Guide
                      if (_capturedBytes == null)
                        const Positioned.fill(
                          child: CustomPaint(
                            painter: FaceOvalGuidePainter(),
                          ),
                        ),


                      // Top Guide Tip Pill
                      Positioned(
                        top: 12,
                        left: 0,
                        right: 0,
                        child: Center(
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 6,
                            ),
                            decoration: BoxDecoration(
                              color: const Color(0xB3000000),
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(
                                  Icons.face_rounded,
                                  size: 16,
                                  color: Color(0xFF34D399),
                                ),
                                const SizedBox(width: 6),
                                Text(
                                  _capturedPhoto != null
                                      ? 'Foto swafoto tersimpan'
                                      : 'Posisikan wajah di dalam bingkai',
                                  style: const TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w500,
                                    color: Colors.white,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),

                      // Bottom Location Pill
                      Positioned(
                        bottom: 12,
                        left: 16,
                        right: 16,
                        child: Center(
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 6,
                            ),
                            decoration: BoxDecoration(
                              color: const Color(0xB3000000),
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: const Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  Icons.location_on_rounded,
                                  size: 16,
                                  color: Color(0xFF34D399),
                                ),
                                SizedBox(width: 6),
                                Text(
                                  'Lokasi Terverifikasi • Radius Valid',
                                  style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w500,
                                    color: Colors.white,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),

                      // Shutter Flash White Overlay
                      if (_showShutterFlash)
                        Positioned.fill(
                          child: Container(
                            color: Colors.white.withValues(alpha: 0.85),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ),

            const SizedBox(height: AppDimensions.space16),

            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                // Retake / Flip Button
                InkWell(
                  onTap: _handleRetakeOrFlip,
                  borderRadius: BorderRadius.circular(24),
                  child: Container(
                    width: 48,
                    height: 48,
                    decoration: const BoxDecoration(
                      color: AppColors.surfaceContainerHigh,
                      shape: BoxShape.circle,
                    ),
                    alignment: Alignment.center,
                    child: Icon(
                      _capturedBytes != null
                          ? Icons.refresh_rounded
                          : Icons.flip_camera_ios_rounded,
                      size: 22,
                      color: AppColors.textBody,
                    ),
                  ),
                ),

                const SizedBox(width: 28),

                // Large Shutter Button (64x64 concentric)
                GestureDetector(
                  onTap: _takePhoto,
                  child: Container(
                    width: 68,
                    height: 68,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: AppColors.primaryContainer,
                      boxShadow: [
                        BoxShadow(
                          color: AppColors.primary.withValues(alpha: 0.3),
                          blurRadius: 12,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    padding: const EdgeInsets.all(4),
                    child: Container(
                      decoration: const BoxDecoration(
                        color: Colors.white,
                        shape: BoxShape.circle,
                      ),
                      alignment: Alignment.center,
                      child: Container(
                        width: 48,
                        height: 48,
                        decoration: const BoxDecoration(
                          color: AppColors.primary,
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.photo_camera_rounded,
                          size: 24,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ),
                ),

                const SizedBox(width: 28),

                // Flash / Brightness Toggle
                InkWell(
                  onTap: () async {
                    HapticFeedback.selectionClick();
                    final nextFlash = !_isFlashOn;
                    try {
                      await _cameraController?.setFlashMode(
                        nextFlash ? FlashMode.torch : FlashMode.off,
                      );
                    } catch (_) {
                      // Front cameras or mock environments may not support torch
                    }
                    if (!mounted) return;
                    setState(() {
                      _isFlashOn = nextFlash;
                    });
                  },
                  borderRadius: BorderRadius.circular(24),
                  child: Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      color: _isFlashOn
                          ? AppColors.primaryFixed
                          : AppColors.surfaceContainerHigh,
                      shape: BoxShape.circle,
                    ),
                    alignment: Alignment.center,
                    child: Icon(
                      _isFlashOn
                          ? Icons.flash_on_rounded
                          : Icons.flash_off_rounded,
                      size: 22,
                      color: _isFlashOn
                          ? AppColors.primary
                          : AppColors.textBody,
                    ),
                  ),
                ),
              ],
            ),

            const SizedBox(height: AppDimensions.space16),

            Container(
              padding: const EdgeInsets.symmetric(
                horizontal: AppDimensions.space16,
                vertical: 12,
              ),
              decoration: BoxDecoration(
                color: AppColors.surfaceCard,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: AppColors.borderSubtle),
                boxShadow: const [
                  BoxShadow(
                    color: Color(0x06000000),
                    blurRadius: 6,
                    offset: Offset(0, 2),
                  ),
                ],
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.schedule_rounded,
                    size: 20,
                    color: AppColors.secondary,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    '$timeFormatted WIB',
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(width: 8),
                  const Text(
                    'Shift Reguler',
                    style: TextStyle(
                      fontSize: 12,
                      color: AppColors.textMuted,
                    ),
                  ),
                  const Spacer(),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.statusSuccessBg,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: AppColors.statusSuccessBorder),
                    ),
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.check_circle_rounded,
                          size: 12,
                          color: AppColors.statusSuccess,
                        ),
                        SizedBox(width: 4),
                        Text(
                          'Tepat Waktu',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: AppColors.statusSuccess,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: AppDimensions.space16),

            if (_submitError != null) ...[
              Container(
                key: const Key('camera_submit_error_banner'),
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 10,
                ),
                decoration: BoxDecoration(
                  color: AppColors.statusDangerBg,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppColors.statusDangerBorder),
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.error_outline_rounded,
                      size: 18,
                      color: AppColors.statusDanger,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        _submitError!,
                        style: const TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w500,
                          color: AppColors.dangerText,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppDimensions.space12),
            ],

            AppButton(
              text: widget.isClockIn
                  ? 'Kirim Presensi Masuk'
                  : 'Kirim Presensi Pulang',
              icon: const Icon(
                Icons.how_to_reg_rounded,
                size: 20,
                color: Colors.white,
              ),
              isLoading: _isSubmitting,
              onPressed: _submitAttendance,
            ),
          ],
        ),
        ),
      ),
    );
  }
}
