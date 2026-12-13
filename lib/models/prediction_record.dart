import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';

/// Datos guardados de una predicción. Los registros antiguos pueden no tener
/// confianza o seguir esperando la fecha del servidor.
class PredictionRecord {
  const PredictionRecord({
    required this.id,
    required this.stage,
    this.date,
    this.confidence,
    this.userId,
    this.imagePath,
    this.shared = false,
  });

  factory PredictionRecord.fromFirestore(String id, Map<String, dynamic> data) {
    final rawStage = data['stage_predicted'];
    final rawTimestamp = data['timestamp'];
    final rawConfidence = data['confidence'];
    final confidence = rawConfidence is num ? rawConfidence.toDouble() : null;
    return PredictionRecord(
      id: id,
      userId: data['user_id'] is String ? data['user_id'] as String : null,
      imagePath:
          data['image_path'] is String &&
                  (data['image_path'] as String).isNotEmpty
              ? data['image_path'] as String
              : null,
      shared: data['shared'] == true,
      stage:
          rawStage is String && rawStage.trim().isNotEmpty
              ? rawStage.trim()
              : 'Sin determinar',
      date: rawTimestamp is Timestamp ? rawTimestamp.toDate() : null,
      confidence:
          confidence != null &&
                  confidence.isFinite &&
                  confidence >= 0 &&
                  confidence <= 1
              ? confidence
              : null,
    );
  }

  final String id;
  final String? userId;
  final String? imagePath;
  final bool shared;
  final String stage;
  final DateTime? date;

  /// Valor entre 0 y 1; null indica que no quedó registrado.
  final double? confidence;

  String get stageLabel =>
      stage.isEmpty
          ? 'Sin determinar'
          : '${stage[0].toUpperCase()}${stage.substring(1).toLowerCase()}';
  String get dateLabel =>
      date == null
          ? 'Fecha no disponible'
          : DateFormat('dd/MM/yyyy · HH:mm').format(date!.toLocal());
  String get confidenceLabel =>
      confidence == null
          ? 'No disponible'
          : '${(confidence! * 100).toStringAsFixed(1)} %';
}
