import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smart_swine/models/prediction_record.dart';
import 'package:smart_swine/screens/analysis_page.dart';
import 'package:smart_swine/screens/data_page.dart';

void main() {
  test('interpreta registros actuales y anteriores sin inventar datos', () {
    final date = DateTime(2026, 5, 14, 10, 30);
    final current = PredictionRecord.fromFirestore('abc', {
      'stage_predicted': 'engorda',
      'timestamp': Timestamp.fromDate(date),
      'confidence': 0.825,
    });
    expect(current.stageLabel, 'Engorda');
    expect(current.dateLabel, '14/05/2026 · 10:30');
    expect(current.confidenceLabel, '82.5 %');
    final photo = PredictionRecord.fromFirestore('foto', {
      'user_id': 'alice',
      'image_path': 'prediction_images/alice/foto',
      'shared': true,
    });
    expect(photo.userId, 'alice');
    expect(photo.imagePath, 'prediction_images/alice/foto');
    expect(photo.shared, isTrue);

    final old = PredictionRecord.fromFirestore('x', {
      'stage_predicted': 'destete',
    });
    expect(old.stageLabel, 'Destete');
    expect(old.dateLabel, 'Fecha no disponible');
    expect(old.confidenceLabel, 'No disponible');
    expect(
      PredictionRecord.fromFirestore('x', {'confidence': 5}).confidence,
      isNull,
    );
    expect(
      PredictionRecord.fromFirestore('x', {
        'confidence': 'no válida',
      }).confidence,
      isNull,
    );
  });

  testWidgets(
    'abre el detalle de la predicción seleccionada y vuelve al historial',
    (tester) async {
      const record = PredictionRecord(
        id: 'registro-123',
        stage: 'crecimiento',
        confidence: .91,
      );
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Builder(
              builder:
                  (context) => HistoryListItem(
                    record: record,
                    onTap:
                        () => Navigator.push(
                          context,
                          MaterialPageRoute<void>(
                            builder: (_) => const DataPage(record: record),
                          ),
                        ),
                  ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Crecimiento'));
      await tester.pumpAndSettle();
      expect(find.text('Detalle del análisis'), findsOneWidget);
      expect(find.text('91.0 %'), findsOneWidget);
      expect(find.text('Peso'), findsOneWidget);
      expect(find.text('Raza'), findsOneWidget);
      expect(find.text('Próximamente'), findsNWidgets(2));
      await tester.drag(find.byType(ListView), const Offset(0, -500));
      await tester.pumpAndSettle();
      expect(find.text('registro-123'), findsOneWidget);
      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(find.text('Detalle del análisis'), findsNothing);
      expect(find.text('Crecimiento'), findsOneWidget);
    },
  );

  testWidgets('un registro antiguo muestra confianza no disponible', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: DataPage(
          record: PredictionRecord(id: 'antiguo', stage: 'destete'),
        ),
      ),
    );
    expect(find.text('No disponible'), findsOneWidget);
    expect(find.text('No se guardó en este registro'), findsOneWidget);
  });
}
