import 'dart:io';
import 'package:flutter/material.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';
import '../services/image_processor.dart';

class PreviewScreen extends StatefulWidget {
  final File imageFile;
  final String phoneNumber;

  const PreviewScreen({
    required this.imageFile,
    required this.phoneNumber,
    super.key,
  });

  @override
  State<PreviewScreen> createState() => _PreviewScreenState();
}

class _PreviewScreenState extends State<PreviewScreen> {
  late ImageProcessor _processor;
  WaterLevelResult? _result;
  bool _isProcessing = true;

  @override
  void initState() {
    super.initState();
    _processor = ImageProcessor();
    _processImage();
  }

  Future<void> _processImage() async {
    try {
      final imageBytes = await widget.imageFile.readAsBytes();
      final result = await _processor.processImage(imageBytes);

      if (mounted) {
        setState(() {
          _result = result;
          _isProcessing = false;
        });
      }

      debugPrint(_processor.getDebugInfo(result));
    } catch (e) {
      if (mounted) {
        setState(() {
          _result = WaterLevelResult(
            message: 'Error al procesar: $e',
          );
          _isProcessing = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black87,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: const Text('Análisis de Imagen'),
        centerTitle: true,
      ),
      body: SingleChildScrollView(
        child: Column(
          children: [
            // Imagen capturada (original o anotada)
            Container(
              margin: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: Colors.blue, width: 2),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.35),
                    blurRadius: 14,
                    offset: const Offset(0, 8),
                  ),
                ],
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: _result?.annotatedImage != null
                    ? Image.memory(_result!.annotatedImage!, fit: BoxFit.cover)
                    : Image.file(widget.imageFile, fit: BoxFit.cover),
              ),
            ),

            // Procesamiento
            if (_isProcessing)
              const Padding(
                padding: EdgeInsets.all(16),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    CircularProgressIndicator(),
                    SizedBox(height: 16),
                    Text(
                      'Analizando imagen...',
                      style: TextStyle(color: Colors.white, fontSize: 16),
                    ),
                  ],
                ),
              )
            else if (_result != null) ...[
              // Resultados del análisis
              _buildResultsSection(_result!),
            ],

            const SizedBox(height: 20),

            // Destino
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 10,
                ),
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.06),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: Colors.green.withOpacity(0.6)),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.telegram, color: Colors.green, size: 20),
                    const SizedBox(width: 10),
                    const Text(
                      "Destino:",
                      style: TextStyle(
                        color: Colors.white70,
                        fontSize: 13,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        widget.phoneNumber,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 13,
                          fontWeight: FontWeight.bold,
                          letterSpacing: 0.8,
                        ),
                        overflow: TextOverflow.ellipsis,
                        textAlign: TextAlign.right,
                      ),
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 20),

            // Botones de compartir y volver a tomar foto
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Expanded(
                  child: _ShareButtonsSection(
                    imageFile: widget.imageFile,
                  ),
                ),
                const SizedBox(width: 12),
                ElevatedButton.icon(
                  icon: const Icon(Icons.camera_alt, color: Colors.white),
                  label: const Text('Volver a tomar',
                      style: TextStyle(color: Colors.white)),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.red,
                    padding: const EdgeInsets.symmetric(
                        vertical: 16, horizontal: 12),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16)),
                  ),
                  onPressed: () => Navigator.of(context).pop(),
                ),
              ],
            ),

            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }

  Widget _buildResultsSection(WaterLevelResult result) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Estado general
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: Colors.green.withOpacity(0.15),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.green.withOpacity(0.5)),
            ),
            child: Row(
              children: [
                const Icon(Icons.check_circle, color: Colors.green, size: 24),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Imagen lista para compartir',
                        style: TextStyle(
                          color: Colors.green,
                          fontWeight: FontWeight.bold,
                          fontSize: 14,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        result.message,
                        style: const TextStyle(
                          color: Colors.white70,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          const Text(
            'Asegúrate de que la etiqueta de la botella sea legible antes de compartir.',
            style: TextStyle(color: Colors.white54, fontSize: 13),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}

class _ShareButtonsSection extends StatelessWidget {
  final File imageFile;

  const _ShareButtonsSection({
    required this.imageFile,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Row(
        children: [
          const SizedBox(width: 12),
          // Botón WhatsApp
          Expanded(
            child: _ShareButton(
              context: context,
              color: const Color(0xFF25D366),
              icon: Icons.chat,
              text: "WHATSAPP",
              onPressed: () => _openWhatsApp(context),
            ),
          ),
          const SizedBox(width: 12),
          // Botón Compartir
          Expanded(
            child: _ShareButton(
              context: context,
              color: Colors.blue,
              icon: Icons.share,
              text: "OTRO",
              onPressed: () => _shareImage(context),
            ),
          ),
        ],
      ),
    );
  }

  Widget _ShareButton({
    required BuildContext context,
    required Color color,
    required IconData icon,
    required String text,
    required VoidCallback onPressed,
  }) {
    return ElevatedButton.icon(
      onPressed: onPressed,
      icon: Icon(icon, size: 22, color: Colors.white),
      label: Text(
        text,
        style: const TextStyle(
          color: Colors.white,
          fontWeight: FontWeight.bold,
          fontSize: 14,
          letterSpacing: 0.8,
        ),
      ),
      style: ElevatedButton.styleFrom(
        backgroundColor: color,
        foregroundColor: Colors.white,
        padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 8),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        elevation: 3,
        shadowColor: Colors.black.withOpacity(0.3),
      ),
    );
  }

  Future<void> _openWhatsApp(BuildContext context) async {
    const String message = "Hola, comparto la medición de mi pluviómetro.";
    final String url =
        "https://wa.me/5630908507?text=${Uri.encodeComponent(message)}";

    try {
      if (await canLaunchUrl(Uri.parse(url))) {
        await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
      } else {
        _shareImage(context);
      }
    } catch (e) {
      _shareImage(context);
    }
  }

  Future<void> _shareImage(BuildContext context) async {
    try {
      await Share.shareXFiles(
        [XFile(imageFile.path)],
        text: "Foto del pluviómetro",
        subject: "Medición de pluviómetro",
      );
    } catch (e) {
      if (context.mounted) {
        _showErrorSnackBar(context, "Error al compartir: ${e.toString()}");
      }
    }
  }

  void _showErrorSnackBar(BuildContext context, String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Colors.red,
        duration: const Duration(seconds: 3),
        action: SnackBarAction(
          label: "OK",
          textColor: Colors.white,
          onPressed: () {
            ScaffoldMessenger.of(context).hideCurrentSnackBar();
          },
        ),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
    );
  }
}
