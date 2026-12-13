import 'package:flutter/material.dart';

import '../models/prediction_record.dart';
import 'prediction_image.dart';

const _ink = Color(0xff572c45);
const _muted = Color(0xff816b78);
const _canvas = Color(0xfffff3f8);
const _pink = Color(0xffd22e8b);

class DataPage extends StatelessWidget {
  const DataPage({super.key, required this.record});
  final PredictionRecord record;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _canvas,
      appBar: AppBar(
        backgroundColor: _canvas,
        foregroundColor: _ink,
        title: const Text(
          'Detalle del análisis',
          style: TextStyle(fontSize: 19, fontWeight: FontWeight.w800),
        ),
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 720),
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
              children: [
                if (record.imagePath != null) ...[
                  ClipRRect(
                    borderRadius: BorderRadius.circular(22),
                    child: AspectRatio(
                      aspectRatio: 16 / 10,
                      child: PredictionImage(record: record),
                    ),
                  ),
                  const SizedBox(height: 16),
                ],
                Container(
                  padding: const EdgeInsets.all(24),
                  decoration: BoxDecoration(
                    color: _ink,
                    borderRadius: BorderRadius.circular(24),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(9),
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: .12),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: const Icon(
                              Icons.pets_rounded,
                              color: Color(0xfff6becf),
                              size: 23,
                            ),
                          ),
                          const SizedBox(width: 12),
                          const Expanded(
                            child: Text(
                              'RESULTADO DE LA PREDICCIÓN',
                              style: TextStyle(
                                color: Color(0xffc5d8ce),
                                fontSize: 10,
                                letterSpacing: 1.2,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 28),
                      const Text(
                        'Etapa detectada',
                        style: TextStyle(
                          color: Color(0xffc5d8ce),
                          fontSize: 14,
                        ),
                      ),
                      const SizedBox(height: 5),
                      Text(
                        record.stageLabel,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 32,
                          height: 1.1,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 22),
                      Container(
                        height: 1,
                        color: Colors.white.withValues(alpha: .18),
                      ),
                      const SizedBox(height: 16),
                      Row(
                        children: [
                          const Icon(
                            Icons.calendar_today_outlined,
                            color: Color(0xffc5d8ce),
                            size: 16,
                          ),
                          const SizedBox(width: 9),
                          Expanded(
                            child: Text(
                              record.dateLabel,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 13,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 28),
                const _SectionTitle(
                  eyebrow: 'DETALLES',
                  title: 'Datos del análisis',
                ),
                const SizedBox(height: 14),
                Container(
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Column(
                    children: [
                      _InfoRow(
                        icon: Icons.track_changes_rounded,
                        title: 'Confianza del modelo',
                        value: record.confidenceLabel,
                        note:
                            record.confidence == null
                                ? 'No se guardó en este registro'
                                : 'Confianza reportada por el modelo',
                      ),
                      const Divider(
                        height: 1,
                        indent: 18,
                        endIndent: 18,
                        color: Color(0xffedf0eb),
                      ),
                      const _InfoRow(
                        icon: Icons.monitor_weight_outlined,
                        title: 'Peso',
                        value: 'Próximamente',
                        note: 'Aún no disponible en el modelo',
                        upcoming: true,
                      ),
                      const Divider(
                        height: 1,
                        indent: 18,
                        endIndent: 18,
                        color: Color(0xffedf0eb),
                      ),
                      const _InfoRow(
                        icon: Icons.category_outlined,
                        title: 'Raza',
                        value: 'Próximamente',
                        note: 'Aún no disponible en el modelo',
                        upcoming: true,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),
                Container(
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    color: const Color(0xfff8e6eb),
                    borderRadius: BorderRadius.circular(18),
                  ),
                  child: const Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(Icons.info_outline_rounded, color: _pink, size: 21),
                      SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          'La predicción es una orientación basada en la imagen. La confianza expresa el resultado del modelo; no es una medición física.',
                          style: TextStyle(
                            color: Color(0xff704456),
                            height: 1.45,
                            fontSize: 13,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 26),
                const Text(
                  'IDENTIFICADOR DEL REGISTRO',
                  style: TextStyle(
                    color: _muted,
                    fontSize: 10,
                    letterSpacing: 1.2,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 7),
                SelectableText(
                  record.id,
                  style: const TextStyle(color: _ink, fontSize: 13),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle({required this.eyebrow, required this.title});
  final String eyebrow;
  final String title;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(
        eyebrow,
        style: const TextStyle(
          color: _pink,
          fontSize: 10,
          letterSpacing: 1.3,
          fontWeight: FontWeight.w800,
        ),
      ),
      const SizedBox(height: 5),
      Text(
        title,
        style: const TextStyle(
          color: _ink,
          fontSize: 21,
          fontWeight: FontWeight.w800,
        ),
      ),
    ],
  );
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({
    required this.icon,
    required this.title,
    required this.value,
    required this.note,
    this.upcoming = false,
  });
  final IconData icon;
  final String title;
  final String value;
  final String note;
  final bool upcoming;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.all(18),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.all(9),
          decoration: BoxDecoration(
            color: upcoming ? const Color(0xfff9edf0) : const Color(0xffe8f0e9),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(icon, color: upcoming ? _pink : _ink, size: 21),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  color: _ink,
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                note,
                style: const TextStyle(
                  color: _muted,
                  fontSize: 12,
                  height: 1.3,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                value,
                style: TextStyle(
                  color: upcoming ? _pink : _ink,
                  fontSize: 15,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
        ),
      ],
    ),
  );
}
