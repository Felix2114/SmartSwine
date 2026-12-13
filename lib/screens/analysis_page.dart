import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../models/prediction_record.dart';
import 'data_page.dart';
import 'share_photos_page.dart';
import 'prediction_image.dart';
import '../services/prediction_service.dart';

const _ink = Color(0xff572c45);
const _muted = Color(0xff816b78);
const _canvas = Color(0xfffff3f8);
const _pink = Color(0xffd22e8b);

class AnalysisPage extends StatefulWidget {
  const AnalysisPage({super.key});

  @override
  State<AnalysisPage> createState() => _AnalysisPageState();
}

class _AnalysisPageState extends State<AnalysisPage> {
  String _search = '';
  Stream<QuerySnapshot<Map<String, dynamic>>>? _logs;

  @override
  void initState() {
    super.initState();
    final user = FirebaseAuth.instance.currentUser;
    if (user != null) {
      _logs =
          FirebaseFirestore.instance
              .collection('prediction_logs')
              .where('user_id', isEqualTo: user.uid)
              .orderBy('timestamp', descending: true)
              .snapshots();
    }
  }

  Future<void> _deleteRecord(PredictionRecord record) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder:
          (context) => AlertDialog(
            title: const Text('¿Eliminar este análisis?'),
            content: const Text(
              'Se borrarán el registro y su foto. Esta acción no se puede deshacer.',
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: const Text('Cancelar'),
              ),
              TextButton(
                onPressed: () => Navigator.pop(context, true),
                child: const Text('Eliminar'),
              ),
            ],
          ),
    );
    if (confirm != true || !mounted) return;
    try {
      await PredictionService().delete(record);
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('Análisis eliminado.')));
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'No se pudo eliminar el análisis. Inténtalo de nuevo.',
            ),
          ),
        );
      }
    }
  }

  Future<void> _sharePhotos(List<PredictionRecord> records) async {
    final available =
        records.where((record) => record.imagePath != null).toList();
    final proceed = await showDialog<bool>(
      context: context,
      builder:
          (context) => AlertDialog(
            title: const Text('¿Quieres compartir tus fotos?'),
            content: const Text(
              'Puedes elegir cuáles aparecerán para otros usuarios de SmartSwine y retirar el acceso después.',
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: const Text('Ahora no'),
              ),
              FilledButton(
                onPressed: () => Navigator.pop(context, true),
                child: const Text('Elegir fotos'),
              ),
            ],
          ),
    );
    if (proceed == true && mounted) {
      await Navigator.push(
        context,
        MaterialPageRoute<void>(
          builder: (_) => SharePhotosPage(records: available),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_logs == null) {
      return const Scaffold(
        body: Center(child: Text('Inicia sesión para consultar tu historial.')),
      );
    }
    return Scaffold(
      backgroundColor: _canvas,
      appBar: AppBar(
        automaticallyImplyLeading: false,
        backgroundColor: _canvas,
        foregroundColor: _ink,
        title: const Text(
          'Historial',
          style: TextStyle(fontWeight: FontWeight.w800),
        ),
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 720),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Padding(
                  padding: EdgeInsets.fromLTRB(20, 4, 20, 18),
                  child: Text(
                    'Tus análisis, en un solo lugar.',
                    style: TextStyle(color: _muted, fontSize: 15),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: TextField(
                    onChanged:
                        (value) => setState(
                          () => _search = value.trim().toLowerCase(),
                        ),
                    decoration: InputDecoration(
                      hintText: 'Buscar por etapa o fecha',
                      prefixIcon: const Icon(
                        Icons.search_rounded,
                        color: _muted,
                      ),
                      filled: true,
                      fillColor: Colors.white,
                      contentPadding: const EdgeInsets.symmetric(vertical: 16),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(16),
                        borderSide: BorderSide.none,
                      ),
                    ),
                  ),
                ),
                Expanded(
                  child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                    stream: _logs,
                    builder: (context, snapshot) {
                      if (snapshot.hasError) {
                        return const _HistoryNotice(
                          icon: Icons.cloud_off_outlined,
                          title: 'No pudimos cargar tu historial',
                          subtitle: 'Revisa tu conexión e inténtalo de nuevo.',
                        );
                      }
                      if (!snapshot.hasData) {
                        return const Center(
                          child: CircularProgressIndicator(color: _ink),
                        );
                      }
                      final records =
                          snapshot.data!.docs
                              .map(
                                (doc) => PredictionRecord.fromFirestore(
                                  doc.id,
                                  doc.data(),
                                ),
                              )
                              .toList();
                      if (records.isEmpty) {
                        return const _HistoryNotice(
                          icon: Icons.analytics_outlined,
                          title: 'Aún no hay análisis',
                          subtitle:
                              'Tus predicciones aparecerán aquí cuando realices tu primer análisis.',
                        );
                      }
                      final filtered =
                          records
                              .where(
                                (record) =>
                                    record.stage.toLowerCase().contains(
                                      _search,
                                    ) ||
                                    record.dateLabel.toLowerCase().contains(
                                      _search,
                                    ),
                              )
                              .toList();
                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Padding(
                            padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
                            child: OutlinedButton.icon(
                              onPressed: () => _sharePhotos(records),
                              icon: const Icon(Icons.ios_share_rounded),
                              label: const Text('Compartir mis fotos'),
                              style: OutlinedButton.styleFrom(
                                foregroundColor: _pink,
                              ),
                            ),
                          ),
                          Padding(
                            padding: const EdgeInsets.fromLTRB(22, 24, 22, 12),
                            child: Text(
                              'RESULTADOS · ${filtered.length} DE ${records.length}',
                              style: const TextStyle(
                                color: _muted,
                                fontSize: 11,
                                letterSpacing: 1.2,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                          if (filtered.isEmpty)
                            const Expanded(
                              child: _HistoryNotice(
                                icon: Icons.search_off_rounded,
                                title: 'Sin resultados',
                                subtitle: 'Prueba con otra etapa o fecha.',
                              ),
                            )
                          else
                            Expanded(
                              child: ListView.builder(
                                padding: const EdgeInsets.fromLTRB(
                                  20,
                                  0,
                                  20,
                                  24,
                                ),
                                itemCount: filtered.length,
                                itemBuilder: (context, index) {
                                  final record = filtered[index];
                                  return HistoryListItem(
                                    record: record,
                                    onDelete: () => _deleteRecord(record),
                                    onTap:
                                        () => Navigator.push(
                                          context,
                                          MaterialPageRoute<void>(
                                            builder:
                                                (_) => DataPage(record: record),
                                          ),
                                        ),
                                  );
                                },
                              ),
                            ),
                        ],
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class HistoryListItem extends StatelessWidget {
  const HistoryListItem({
    super.key,
    required this.record,
    required this.onTap,
    this.onDelete,
  });
  final PredictionRecord record;
  final VoidCallback onTap;
  final VoidCallback? onDelete;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Material(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        child: InkWell(
          borderRadius: BorderRadius.circular(18),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                Container(
                  width: 46,
                  height: 46,
                  decoration: BoxDecoration(
                    color: const Color(0xffe6efe8),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  clipBehavior: Clip.antiAlias,
                  child:
                      record.imagePath == null
                          ? const Icon(Icons.pets_rounded, color: _ink)
                          : PredictionImage(record: record),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        record.stageLabel,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: _ink,
                          fontSize: 17,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        record.dateLabel,
                        style: const TextStyle(color: _muted, fontSize: 13),
                      ),
                    ],
                  ),
                ),
                if (record.shared)
                  const Icon(Icons.public_rounded, size: 18, color: _pink),
                if (onDelete != null)
                  IconButton(
                    tooltip: 'Eliminar análisis',
                    onPressed: onDelete,
                    icon: const Icon(
                      Icons.delete_outline_rounded,
                      color: _pink,
                    ),
                  )
                else
                  const Icon(
                    Icons.arrow_forward_rounded,
                    color: _pink,
                    size: 21,
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _HistoryNotice extends StatelessWidget {
  const _HistoryNotice({
    required this.icon,
    required this.title,
    required this.subtitle,
  });
  final IconData icon;
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(28),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 42, color: _muted),
          const SizedBox(height: 16),
          Text(
            title,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: _ink,
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            subtitle,
            textAlign: TextAlign.center,
            style: const TextStyle(color: _muted, height: 1.5),
          ),
        ],
      ),
    ),
  );
}
