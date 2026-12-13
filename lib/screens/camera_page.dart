import 'dart:convert';
import 'dart:typed_data';
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:image_picker/image_picker.dart';
import 'package:http/http.dart' as http;
import 'package:rflutter_alert/rflutter_alert.dart';

import '../services/prediction_service.dart';

const Color _primaryColor = Color.fromARGB(255, 243, 33, 205);
const Color _secondaryGreen = Color.fromARGB(255, 30, 130, 76);
const Color _backgroundColor = Color(0xfff8e8ff);

class CameraPage extends StatefulWidget {
  const CameraPage({super.key});

  @override
  State<CameraPage> createState() => _CameraPageState();
}

class _CameraPageState extends State<CameraPage> {
  final ImagePicker _picker = ImagePicker();

  Uint8List? _imageBytes;
  String? _imageContentType;
  bool _isLoading = false;

  // CAMBIO 1: URL CORREGIDA. Apuntando al endpoint "/predict" de tu app.py
  final url = Uri.parse("https://smartswine-poke.onrender.com/predict");

  Future<void> _pickAndPredictImage(ImageSource source) async {
    if (_isLoading) return;
    setState(() {
      _isLoading = true;
      _imageBytes = null;
    });
    try {
      final selected = await _picker.pickImage(
        source: source,
        imageQuality: 85,
        maxWidth: 2000,
        maxHeight: 2000,
      );
      if (selected == null) return;
      final bytes = await selected.readAsBytes();
      if (bytes.isEmpty || bytes.length > PredictionService.maxImageBytes) {
        _showErrorDialog('Selecciona una imagen de hasta 12 MB.');
        return;
      }
      if (!mounted) return;
      setState(() {
        _imageBytes = bytes;
        _imageContentType = selected.mimeType;
      });
      await _startPrediction();
    } catch (_) {
      _showErrorDialog('No se pudo abrir la imagen. Inténtalo de nuevo.');
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _startPrediction() async {
    final bytes = _imageBytes;
    if (bytes == null) return;

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => const Center(child: CircularProgressIndicator()),
    );
    var dialogOpen = true;
    try {
      final request = http.MultipartRequest('POST', url);
      request.files.add(
        http.MultipartFile.fromBytes('image', bytes, filename: 'cerdo.jpg'),
      );
      final streamedResponse = await request.send();
      final res = await http.Response.fromStream(streamedResponse);
      if (!mounted) return;
      Navigator.pop(context);
      dialogOpen = false;

      if (res.statusCode == 200) {
        final jsonPrediction = jsonDecode(res.body);
        final detectedClass = jsonPrediction['class'] as String;
        final confidenceValue =
            (jsonPrediction['confidence'] as num).toDouble();
        var saved = true;
        try {
          await PredictionService().save(
            stage: detectedClass,
            confidence: confidenceValue,
            image: bytes,
            contentType: _imageContentType,
          );
        } catch (_) {
          saved = false;
        }
        if (!mounted) return;
        _showPredictionResult(
          true,
          'Predicción exitosa',
          'Etapa detectada: ${detectedClass.toUpperCase()}\n'
              'Confianza: ${(confidenceValue * 100).toStringAsFixed(2)}%'
              '${saved ? '' : '\nNo se pudo guardar el resultado en el historial.'}',
        );
      } else {
        String errorMessage = 'El servidor devolvió ${res.statusCode}.';
        try {
          final errorBody = jsonDecode(res.body);
          if (errorBody['error'] is String) errorMessage = errorBody['error'];
        } catch (_) {
          // Se conserva el estado HTTP si la respuesta no es JSON.
        }
        _showPredictionResult(false, 'Error de API', errorMessage);
      }
    } catch (_) {
      if (!mounted) return;
      if (dialogOpen) Navigator.pop(context);
      _showPredictionResult(
        false,
        'Error de conexión',
        'No se pudo completar la predicción. Inténtalo de nuevo.',
      );
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _showPredictionResult(bool success, String title, String desc) {
    AlertType type = success ? AlertType.success : AlertType.error;
    Color buttonColor = success ? _secondaryGreen : _primaryColor;

    Alert(
      context: context,
      type: type,
      title: title,
      desc: desc,
      buttons: [
        DialogButton(
          onPressed: () => Navigator.pop(context),
          color: buttonColor,
          width: 120,
          child: Text(
            "OK",
            style: GoogleFonts.poppins(color: Colors.white, fontSize: 18),
          ),
        ),
      ],
    ).show();
  }

  void _showErrorDialog(String message) {
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(message, style: GoogleFonts.poppins()),
          backgroundColor: Colors.red.shade700,
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _backgroundColor,
      appBar: AppBar(
        title: Text(
          "Análisis de etapa del cerdo",
          style: GoogleFonts.poppins(fontWeight: FontWeight.w600),
        ),
        backgroundColor: Colors.white,
        foregroundColor: _primaryColor,
        elevation: 1,
        centerTitle: true,
      ),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(30.0),
          child: Column(
            children: [
              Text(
                'Predicción sobre la imagen del cerdo',
                textAlign: TextAlign.center,
                style: GoogleFonts.poppins(
                  fontSize: 26,
                  fontWeight: FontWeight.w800,
                  color: _primaryColor,
                ),
              ),
              const SizedBox(height: 40),

              _SelectionCard(
                title: 'Tomar Foto',
                subtitle: 'Usar la cámara para analizar un cerdo.',
                icon: Icons.camera_alt_rounded,
                color: _primaryColor,
                onTap:
                    _isLoading
                        ? null
                        : () => _pickAndPredictImage(ImageSource.camera),
                isLoading: _isLoading,
                tag: 'CÁMARA',
              ),

              const SizedBox(height: 20),

              _SelectionCard(
                title: 'Subir Imagen',
                subtitle: 'Selecciona una foto desde la galería.',
                icon: Icons.photo_library_rounded,
                color: _secondaryGreen,
                onTap:
                    _isLoading
                        ? null
                        : () => _pickAndPredictImage(ImageSource.gallery),
                isLoading: _isLoading,
                tag: 'ARCHIVO',
              ),

              const SizedBox(height: 40),

              if (_imageBytes != null)
                Column(
                  children: [
                    Text(
                      "Última imagen analizada:",
                      style: GoogleFonts.poppins(fontSize: 15),
                    ),
                    const SizedBox(height: 10),
                    Image.memory(
                      _imageBytes!,
                      width: 200,
                      height: 200,
                      fit: BoxFit.cover,
                    ),
                  ],
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SelectionCard extends StatelessWidget {
  final String title;
  final String subtitle;
  final IconData icon;
  final Color color;
  final VoidCallback? onTap;
  final bool isLoading;
  final String tag;

  const _SelectionCard({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.color,
    required this.onTap,
    required this.isLoading,
    required this.tag,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 8,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Container(
          padding: const EdgeInsets.all(22),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: color.withValues(alpha: 0.3)),
          ),
          child: Row(
            children: [
              Icon(icon, size: 40, color: color),
              const SizedBox(width: 15),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: GoogleFonts.poppins(
                        fontSize: 20,
                        fontWeight: FontWeight.w600,
                        color: Colors.black87,
                      ),
                    ),
                    Text(
                      subtitle,
                      style: GoogleFonts.poppins(
                        fontSize: 14,
                        color: Colors.black54,
                      ),
                    ),
                  ],
                ),
              ),
              isLoading
                  ? const CircularProgressIndicator()
                  : const Icon(Icons.arrow_forward_ios, color: Colors.grey),
            ],
          ),
        ),
      ),
    );
  }
}
