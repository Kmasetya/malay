import 'package:flutter/material.dart';
import 'package:camera/camera.dart';
import 'package:google_mlkit_face_detection/google_mlkit_face_detection.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:lomba/src/pages/scan/hasil_scan.dart';

class ScanPage extends StatefulWidget {
  const ScanPage({super.key});

  @override
  State<ScanPage> createState() => _ScanPageState();
}

class _ScanPageState extends State<ScanPage> {
  CameraController? _controller;
  List<CameraDescription>? _cameras;
  bool _isCameraInitialized = false;
  bool _isProcessing = false;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _initCamera();
  }

  Future<void> _initCamera() async {
    try {
      _cameras = await availableCameras();

      if (_cameras == null || _cameras!.isEmpty) {
        setState(() {
          _errorMessage = 'Tidak ada kamera yang tersedia.';
        });
        return;
      }

      // Prioritas utama: kamera depan (front)
      final cameraToUse = _cameras!.firstWhere(
        (camera) => camera.lensDirection == CameraLensDirection.front,
        orElse: () => _cameras!.first, // fallback ke kamera pertama
      );

      _controller = CameraController(
        cameraToUse,
        ResolutionPreset.high,
        enableAudio: false,
        imageFormatGroup: ImageFormatGroup.jpeg,
      );

      await _controller!.initialize();

      if (mounted) {
        setState(() {
          _isCameraInitialized = true;
        });
      }
    } on CameraException catch (e) {
      debugPrint("CameraException: ${e.code} - ${e.description}");
      if (mounted) {
        setState(() {
          _errorMessage = 'Gagal mengakses kamera: ${e.description}';
        });
      }
    } catch (e) {
      debugPrint("Error initializing camera: $e");
      if (mounted) {
        setState(() {
          _errorMessage = 'Terjadi kesalahan saat membuka kamera.';
        });
      }
    }
  }

  @override
  void dispose() {
    _controller?.dispose();
    super.dispose();
  }

  Future<void> _captureAndDetectFace() async {
    if (_controller == null ||
        !_controller!.value.isInitialized ||
        _isProcessing) {
      return;
    }

    setState(() {
      _isProcessing = true;
    });

    try {
      // 1. Ambil foto
      final XFile file = await _controller!.takePicture();

      double? asimetryScore;
      bool? facialDroop;
      String? mouthStatus;

      // ML Kit Face Detection (tidak didukung di Web Chrome)
      if (!kIsWeb) {
        final inputImage = InputImage.fromFilePath(file.path);
        final options = FaceDetectorOptions(
          enableClassification: true,
          enableTracking: false,
          enableLandmarks: true,
          enableContours: true,
          performanceMode: FaceDetectorMode.accurate,
        );
        final faceDetector = FaceDetector(options: options);

        final List<Face> faces = await faceDetector.processImage(inputImage);

        if (faces.isNotEmpty) {
          final Face face = faces.first;

          // Deteksi Landmark Mulut
          final leftMouth = face.landmarks[FaceLandmarkType.leftMouth];
          final rightMouth = face.landmarks[FaceLandmarkType.rightMouth];

          double asymmetryScore = 0.0;

          if (leftMouth != null && rightMouth != null) {
            // Hitung selisih tinggi (Y) antara bibir kiri dan kanan
            asymmetryScore =
                (leftMouth.position.y.toDouble() -
                        rightMouth.position.y.toDouble())
                    .abs();
          }

          asimetryScore = asymmetryScore;

          // Logika sederhana: jika selisih > 5, anggap asimetris (Droop)
          if (asymmetryScore > 5.0) {
            facialDroop = true;
            mouthStatus = 'asymmetrical mouth';
          } else {
            facialDroop = false;
            mouthStatus = 'normal mouth';
          }
        } else {
          asimetryScore = 0.0;
          facialDroop = false;
          mouthStatus = 'no face detected';
        }

        faceDetector.close();
      } else {
        // Fallback untuk Web
        asimetryScore = 0.0;
        facialDroop = false;
        mouthStatus = 'web not supported';
      }

      if (mounted) {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => HasilScanPage(
              imagePath: file.path,
              asimetryScore: asimetryScore,
              facialDroop: facialDroop,
              mouthStatus: mouthStatus,
            ),
          ),
        );
      }
    } catch (e) {
      debugPrint("Error detecting face: $e");
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Terjadi kesalahan: $e')));
      }
    } finally {
      if (mounted) {
        setState(() {
          _isProcessing = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF67B5C6),
      body: Stack(
        children: [
          // 1. Camera Feed
          if (_isCameraInitialized && _controller != null)
            SizedBox.expand(
              child: FittedBox(
                fit: BoxFit.cover,
                child: SizedBox(
                  width: _controller!.value.previewSize?.height ?? 1,
                  height: _controller!.value.previewSize?.width ?? 1,
                  child: CameraPreview(_controller!),
                ),
              ),
            )
          else if (_errorMessage != null)
            Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Text(
                  _errorMessage!,
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: Colors.white, fontSize: 16),
                ),
              ),
            )
          else
            const Center(child: CircularProgressIndicator(color: Colors.white)),

          // 2. Overlay Bingkai Scan
          SafeArea(
            child: Column(
              children: [
                // AppBar Custom
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 12,
                  ),
                  child: Row(
                    children: [
                      GestureDetector(
                        onTap: () => Navigator.pop(context),
                        child: Container(
                          width: 42,
                          height: 42,
                          decoration: const BoxDecoration(
                            color: Colors.white,
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            Icons.arrow_back,
                            color: Color(0xFF1A1A1A),
                            size: 20,
                          ),
                        ),
                      ),
                      const Expanded(
                        child: Center(
                          child: Text(
                            'Scan',
                            style: TextStyle(
                              color: Color(0xFF1A1A1A),
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 42), // Balance
                    ],
                  ),
                ),

                // Frame Scan (4 Siku)
                Expanded(
                  child: Center(
                    child: Container(
                      width: 280,
                      height: 280,
                      decoration: BoxDecoration(
                        border: Border.all(color: Colors.transparent),
                      ),
                      child: Stack(
                        children: [
                          // Top Left
                          Positioned(
                            top: 0,
                            left: 0,
                            child: _buildCorner(
                              top: true,
                              left: true,
                              right: false,
                              bottom: false,
                            ),
                          ),
                          // Top Right
                          Positioned(
                            top: 0,
                            right: 0,
                            child: _buildCorner(
                              top: true,
                              left: false,
                              right: true,
                              bottom: false,
                            ),
                          ),
                          // Bottom Left
                          Positioned(
                            bottom: 0,
                            left: 0,
                            child: _buildCorner(
                              top: false,
                              left: true,
                              right: false,
                              bottom: true,
                            ),
                          ),
                          // Bottom Right
                          Positioned(
                            bottom: 0,
                            right: 0,
                            child: _buildCorner(
                              top: false,
                              left: false,
                              right: true,
                              bottom: true,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),

                // Bottom Bar Putih
                Container(
                  width: double.infinity,
                  height: 140,
                  decoration: const BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.only(
                      topLeft: Radius.circular(40),
                      topRight: Radius.circular(40),
                    ),
                  ),
                  child: Center(
                    child: GestureDetector(
                      onTap: () => _captureAndDetectFace(),
                      child: Container(
                        width: 76,
                        height: 76,
                        decoration: BoxDecoration(
                          color: const Color(0xFF2D2D2D),
                          shape: BoxShape.circle,
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withOpacity(0.2),
                              blurRadius: 15,
                              spreadRadius: 2,
                              offset: const Offset(0, 5),
                            ),
                          ],
                        ),
                        child: _isProcessing
                            ? const CircularProgressIndicator(
                                color: Colors.white,
                              )
                            : const Icon(
                                Icons.person_pin_circle_rounded,
                                color: Colors.white,
                                size: 40,
                              ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // Membuat siku sudut rounded
  Widget _buildCorner({
    required bool top,
    required bool bottom,
    required bool left,
    required bool right,
  }) {
    const double size = 50;
    const double thickness = 6;
    const double radius = 24;

    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        border: Border(
          top: top
              ? const BorderSide(color: Colors.white, width: thickness)
              : BorderSide.none,
          bottom: bottom
              ? const BorderSide(color: Colors.white, width: thickness)
              : BorderSide.none,
          left: left
              ? const BorderSide(color: Colors.white, width: thickness)
              : BorderSide.none,
          right: right
              ? const BorderSide(color: Colors.white, width: thickness)
              : BorderSide.none,
        ),
        borderRadius: BorderRadius.only(
          topLeft: (top && left) ? const Radius.circular(radius) : Radius.zero,
          topRight: (top && right)
              ? const Radius.circular(radius)
              : Radius.zero,
          bottomLeft: (bottom && left)
              ? const Radius.circular(radius)
              : Radius.zero,
          bottomRight: (bottom && right)
              ? const Radius.circular(radius)
              : Radius.zero,
        ),
      ),
    );
  }
}
