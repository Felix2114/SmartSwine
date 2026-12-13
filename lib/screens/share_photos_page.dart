import 'package:flutter/material.dart';
import '../models/prediction_record.dart';
import '../services/prediction_service.dart';
import 'prediction_image.dart';

class SharePhotosPage extends StatefulWidget {
  const SharePhotosPage({super.key, required this.records});
  final List<PredictionRecord> records;
  @override
  State<SharePhotosPage> createState() => _SharePhotosPageState();
}

class _SharePhotosPageState extends State<SharePhotosPage> {
  late final Map<String, bool> _selected;
  late final Map<String, bool> _original;
  bool _saving = false;
  @override
  void initState() {
    super.initState();
    _selected = {for (final record in widget.records) record.id: record.shared};
    _original = Map.of(_selected);
  }

  Future<void> _save() async {
    setState(() => _saving = true);
    final service = PredictionService();
    var failures = 0;
    for (final record in widget.records) {
      final value = _selected[record.id]!;
      if (value == _original[record.id]) continue;
      try {
        await service.setShared(record, value);
        _original[record.id] = value;
      } catch (_) {
        failures++;
      }
    }
    if (!mounted) return;
    setState(() => _saving = false);
    if (failures == 0) {
      Navigator.pop(context);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Preferencias de fotos actualizadas.')),
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'No se pudieron actualizar $failures fotos. Inténtalo de nuevo.',
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: const Color(0xfffff3f8),
    appBar: AppBar(
      title: const Text('Compartir fotos'),
      backgroundColor: const Color(0xfffff3f8),
    ),
    body: SafeArea(
      child: Column(
        children: [
          const Padding(
            padding: EdgeInsets.all(20),
            child: Text(
              'Selecciona las fotos que podrán ver los usuarios de SmartSwine. Puedes dejar de compartirlas en cualquier momento.',
              style: TextStyle(height: 1.45),
            ),
          ),
          Expanded(
            child:
                widget.records.isEmpty
                    ? const Center(
                      child: Text(
                        'Aún no tienes fotos guardadas para compartir.',
                      ),
                    )
                    : ListView.builder(
                      itemCount: widget.records.length,
                      itemBuilder: (context, index) {
                        final record = widget.records[index];
                        return CheckboxListTile(
                          value: _selected[record.id],
                          onChanged:
                              _saving
                                  ? null
                                  : (value) => setState(
                                    () => _selected[record.id] = value ?? false,
                                  ),
                          secondary: ClipRRect(
                            borderRadius: BorderRadius.circular(10),
                            child: SizedBox(
                              width: 52,
                              height: 52,
                              child: PredictionImage(record: record),
                            ),
                          ),
                          title: Text(record.stageLabel),
                          subtitle: Text(record.dateLabel),
                          activeColor: const Color(0xffd22f83),
                        );
                      },
                    ),
          ),
          Padding(
            padding: const EdgeInsets.all(20),
            child: SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: _saving ? null : _save,
                style: FilledButton.styleFrom(
                  backgroundColor: const Color(0xffc83a7a),
                  padding: const EdgeInsets.all(16),
                ),
                child: Text(_saving ? 'Guardando...' : 'Guardar selección'),
              ),
            ),
          ),
        ],
      ),
    ),
  );
}
