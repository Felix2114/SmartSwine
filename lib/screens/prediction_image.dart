import 'dart:typed_data';
import 'package:flutter/material.dart';
import '../models/prediction_record.dart';
import '../services/prediction_service.dart';

class PredictionImage extends StatefulWidget {
  const PredictionImage({
    super.key,
    required this.record,
    this.fit = BoxFit.cover,
  });
  final PredictionRecord record;
  final BoxFit fit;
  @override
  State<PredictionImage> createState() => _PredictionImageState();
}

class _PredictionImageState extends State<PredictionImage> {
  Future<Uint8List?>? _image;
  void _load() {
    _image =
        widget.record.imagePath == null
            ? null
            : PredictionService().loadImage(widget.record);
  }

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void didUpdateWidget(covariant PredictionImage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.record.imagePath != widget.record.imagePath) _load();
  }

  @override
  Widget build(BuildContext context) {
    if (_image == null) {
      return const _ImagePlaceholder(icon: Icons.image_not_supported_outlined);
    }
    return FutureBuilder<Uint8List?>(
      future: _image,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return const _ImagePlaceholder(icon: Icons.image_outlined);
        }
        if (snapshot.hasError || snapshot.data == null) {
          return const _ImagePlaceholder(icon: Icons.broken_image_outlined);
        }
        return Image.memory(
          snapshot.data!,
          fit: widget.fit,
          width: double.infinity,
          height: double.infinity,
          errorBuilder:
              (_, __, ___) =>
                  const _ImagePlaceholder(icon: Icons.broken_image_outlined),
        );
      },
    );
  }
}

class _ImagePlaceholder extends StatelessWidget {
  const _ImagePlaceholder({required this.icon});
  final IconData icon;
  @override
  Widget build(BuildContext context) => Container(
    color: const Color(0xfff7e5ec),
    child: Center(child: Icon(icon, color: const Color(0xffbe6c8d), size: 30)),
  );
}
