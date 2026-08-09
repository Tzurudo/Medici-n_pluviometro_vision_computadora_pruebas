import 'dart:io';
import 'dart:async';
import 'dart:math' as math;
import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:path/path.dart' as path;
import 'package:path_provider/path_provider.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:sensors_plus/sensors_plus.dart';
import '../widgets/pluviometer_ui.dart';
import 'preview_screen.dart';

enum CameraStage { aligningMold, leveling }

class CameraScreen extends StatefulWidget {
  const CameraScreen({super.key});

  @override
  State<CameraScreen> createState() => _CameraScreenState();
}

class _CameraScreenState extends State<CameraScreen> {
  CameraController? _controller;
  String? _cameraError;

  // Control de etapas de la cámara
  CameraStage _currentStage = CameraStage.aligningMold;

  bool ready = false;
  bool torchOn = false;
  bool isTakingPicture = false;

  // Seguimiento de inclinación (burbuja)
  StreamSubscription<AccelerometerEvent>? _accelSub;
  double _tiltX = 0.0;
  double _tiltY = 0.0;
  bool _isLevel = false;
  static const double _angleThreshold = 3.5; // grados de desviación aceptable

  final String phoneNumber = "5630908507";

  @override
  void initState() {
    super.initState();
    _initCamera();
    _initLeveling();
  }

  void _nextStage() {
    setState(() {
      _currentStage = CameraStage.leveling;
    });
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Molde alineado. Ahora nivela la burbuja.'),
        duration: Duration(seconds: 2),
        backgroundColor: Colors.blueAccent,
      ),
    );
  }

  void _initLeveling() {
    double smoothedX = 0;
    double smoothedY = 0;
    const double alpha =
        0.15; // Factor de suavizado (0.1 = suave, 1 = instantáneo)

    _accelSub = accelerometerEventStream().listen((AccelerometerEvent event) {
      if (mounted) {
        final double x = event.x;
        final double y = event.y;
        final double z = event.z;

        // Inclinación lateral y frontal para móvil vertical
        final double rawAngleX = math.atan2(x, y) * 180 / math.pi;
        final double rawAngleY =
            math.atan2(z, math.sqrt(x * x + y * y)) * 180 / math.pi;

        // Aplicamos filtro de paso bajo para evitar vibraciones (temblor de manos)
        smoothedX = (alpha * rawAngleX) + ((1.0 - alpha) * smoothedX);
        smoothedY = (alpha * rawAngleY) + ((1.0 - alpha) * smoothedY);

        setState(() {
          _tiltX = smoothedX;
          _tiltY = smoothedY;
          _isLevel =
              _tiltX.abs() < _angleThreshold && _tiltY.abs() < _angleThreshold;
        });
      }
    });
  }

  void _onCapturePressed() {
    if (!_isLevel) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Ajusta la burbuja antes de capturar la foto.'),
          duration: Duration(milliseconds: 1500),
          backgroundColor: Colors.orange,
        ),
      );
      return;
    }

    _takePicture();
  }

  Future<void> _initCamera() async {
    try {
      final status = await Permission.camera.request();
      if (!status.isGranted) {
        if (mounted) {
          setState(() {
            ready = false;
            _cameraError =
                'Permiso de cámara denegado. Actívalo en Ajustes para usar la cámara.';
          });
        }
        return;
      }

      final cameras = await availableCameras();

      final backCamera = cameras.firstWhere(
        (c) => c.lensDirection == CameraLensDirection.back,
        orElse: () => cameras.first,
      );

      _controller = CameraController(
        backCamera,
        ResolutionPreset.high,
        enableAudio: false,
        imageFormatGroup: ImageFormatGroup.jpeg,
      );

      await _controller!.initialize();

      if (mounted) {
        setState(() {
          ready = true;
          _cameraError = null;
        });
      }
    } catch (e) {
      debugPrint('Error cámara: $e');
      if (mounted) {
        setState(() {
          ready = false;
          _cameraError =
              'Error al inicializar la cámara. Revisa permisos o intenta de nuevo.';
        });
      }
    }
  }

  Future<void> _toggleTorch() async {
    if (_controller == null) return;

    try {
      if (torchOn) {
        await _controller!.setFlashMode(FlashMode.off);
      } else {
        await _controller!.setFlashMode(FlashMode.torch);
      }

      if (mounted) setState(() => torchOn = !torchOn);
    } catch (e) {
      debugPrint('Error torch: $e');
    }
  }

  Future<void> _takePicture() async {
    if (_controller == null || isTakingPicture) return;

    setState(() => isTakingPicture = true);

    try {
      if (_controller != null) {
        try {
          if (torchOn) {
            await _controller!.setFlashMode(FlashMode.torch);
          } else {
            await _controller!.setFlashMode(FlashMode.off);
          }
        } catch (e) {
          debugPrint('No se pudo configurar flash: $e');
        }
      }
      await _controller!.setFocusMode(FocusMode.auto);
      await _controller!.setExposureMode(ExposureMode.auto);

      final image = await _controller!.takePicture();

      final appDir = await getApplicationDocumentsDirectory();
      final fileName = 'botella_${DateTime.now().millisecondsSinceEpoch}.jpg';
      final savedImage = File(path.join(appDir.path, fileName));

      await File(image.path).copy(savedImage.path);

      if (mounted) {
        Navigator.of(context).push(
          MaterialPageRoute(
            builder: (context) =>
                PreviewScreen(imageFile: savedImage, phoneNumber: phoneNumber),
          ),
        );
      }
    } catch (e) {
      debugPrint('Error al tomar foto: $e');

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Error al tomar la fotografía'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => isTakingPicture = false);
    }
  }

  @override
  void dispose() {
    _accelSub?.cancel();
    try {
      _controller?.setFlashMode(FlashMode.off);
    } catch (_) {}
    _controller?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!ready || _controller == null) {
      return Scaffold(
        backgroundColor: Colors.black,
        body: Center(
          child: _cameraError == null
              ? const Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    CircularProgressIndicator(),
                    SizedBox(height: 18),
                    Text(
                      'Inicializando cámara...',
                      style: TextStyle(color: Colors.white),
                    ),
                  ],
                )
              : Padding(
                  padding: const EdgeInsets.all(24.0),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(Icons.error_outline,
                          color: Colors.red, size: 68),
                      const SizedBox(height: 20),
                      Text(
                        _cameraError!,
                        style:
                            const TextStyle(color: Colors.white, fontSize: 16),
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 24),
                      ElevatedButton(
                        onPressed: _initCamera,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.blue,
                          padding: const EdgeInsets.symmetric(
                              horizontal: 32, vertical: 14),
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(30)),
                        ),
                        child: const Text('Reintentar',
                            style: TextStyle(
                                fontSize: 16, fontWeight: FontWeight.bold)),
                      ),
                    ],
                  ),
                ),
        ),
      );
    }

    final size = MediaQuery.of(context).size;
    var scale = size.aspectRatio * _controller!.value.aspectRatio;
    if (scale < 1) scale = 1 / scale;

    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        children: [
          // Cámara
          Transform.scale(
            scale: scale,
            child: Center(child: CameraPreview(_controller!)),
          ),

          // Overlay suave
          Positioned.fill(
            child: IgnorePointer(
              child: Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Colors.black.withOpacity(0.55),
                      Colors.transparent,
                      Colors.transparent,
                      Colors.black.withOpacity(0.60),
                    ],
                  ),
                ),
              ),
            ),
          ),

          // Molde botella (Solo en etapa de alineación)
          if (_currentStage == CameraStage.aligningMold)
            Center(
              child: Container(
                margin: const EdgeInsets.symmetric(horizontal: 30),
                height: size.height * 0.90,
                child: CustomPaint(
                  painter: BottleMoldPainter(),
                  size: Size.infinite,
                ),
              ),
            ),

          // Burbuja de Nivelación (Leveling Indicator)
          if (_currentStage == CameraStage.leveling)
            Center(
              child: LevelingIndicator(
                tiltX: _tiltX,
                tiltY: _tiltY,
                isLevel: _isLevel,
              ),
            ),

          // Mensaje de instrucción
          Positioned(
            top: 120,
            left: 16,
            right: 16,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              decoration: BoxDecoration(
                color: Colors.black.withOpacity(0.55),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: Colors.white24),
              ),
              child: Column(
                children: <Widget>[
                  Text(
                    _currentStage == CameraStage.aligningMold
                        ? 'Alinea la botella con el molde verde'
                        : (_isLevel
                            ? 'Burbuja centrada, listo para capturar'
                            : 'Ajusta la burbuja antes de tomar la foto'),
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                      fontSize: 13,
                    ),
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            ),
          ),

          // Linterna
          Positioned(
            top: 55,
            right: 18,
            child: PluviometerIconButton(
              icon: torchOn ? Icons.flashlight_off : Icons.flashlight_on,
              isActive: torchOn,
              onTap: _toggleTorch,
              tooltip: 'Lámpara',
            ),
          ),

          // Botones de acción
          Positioned(
            bottom: 35,
            left: 0,
            right: 0,
            child: Center(
              child: _currentStage == CameraStage.aligningMold
                  ? PluviometerCheckmarkButton(onTap: _nextStage)
                  : PluviometerCaptureButton(
                      isTakingPicture: isTakingPicture,
                      isReady: _isLevel,
                      onTap: _onCapturePressed,
                    ),
            ),
          ),
        ],
      ),
    );
  }
}
