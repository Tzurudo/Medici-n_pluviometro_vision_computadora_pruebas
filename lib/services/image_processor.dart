import 'dart:typed_data';

// ──────────────────────────────────────────────────────────────────────────────
// Modelos de datos (Simplificados)
// ──────────────────────────────────────────────────────────────────────────────

class WaterLevelResult {
  final String message;
  final Uint8List? annotatedImage;

  const WaterLevelResult({
    required this.message,
    this.annotatedImage,
  });
}

// ──────────────────────────────────────────────────────────────────────────────
// Clase pública
// ──────────────────────────────────────────────────────────────────────────────

class ImageProcessor {
  Future<WaterLevelResult> processImage(Uint8List imageBytes) async {
    // Ya no realizamos detección automática para priorizar calidad visual de la etiqueta
    return WaterLevelResult(
      message: 'Foto capturada con éxito',
      annotatedImage: imageBytes,
    );
  }

  String getDebugInfo(WaterLevelResult result) => result.message;
}
