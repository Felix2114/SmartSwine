import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../models/prediction_record.dart';
import '../services/prediction_service.dart';
import 'chat_page.dart';
import 'data_page.dart';
import 'prediction_image.dart';

const _pink = Color(0xffd92c9b);
const _ink = Color(0xff492d3f);

class FunHomePage extends StatefulWidget {
  const FunHomePage({super.key});
  @override
  State<FunHomePage> createState() => _FunHomePageState();
}

class _FunHomePageState extends State<FunHomePage> {
  late final Stream<QuerySnapshot<Map<String, dynamic>>> _mine;
  late final Stream<QuerySnapshot<Map<String, dynamic>>> _community;
  @override
  void initState() {
    super.initState();
    final service = PredictionService();
    _mine = service.myPredictions(limit: 30);
    _community = service.sharedPredictions();
  }

  @override
  Widget build(BuildContext context) {
    final name = FirebaseAuth.instance.currentUser?.displayName?.trim();
    return Scaffold(
      backgroundColor: const Color(0xfffff3f8),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 800),
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 18, 20, 30),
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '¡Hola ${name == null || name.isEmpty ? 'porcicultor' : name}!',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: _pink,
                              fontSize: 27,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                          const Text(
                            '¿Listo para explorar?',
                            style: TextStyle(
                              color: Color(0xff7e6874),
                              fontSize: 15,
                            ),
                          ),
                        ],
                      ),
                    ),
                    ClipOval(
                      child: Image.asset(
                        'assets/logoSmartSwine.jpeg',
                        width: 62,
                        height: 62,
                        fit: BoxFit.cover,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 28),
                Material(
                  color: const Color(0xffba5274),
                  borderRadius: BorderRadius.circular(24),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(24),
                    onTap:
                        () => Navigator.push(
                          context,
                          MaterialPageRoute<void>(
                            builder: (_) => const ChatPage(),
                          ),
                        ),
                    child: Container(
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(24),
                        gradient: const LinearGradient(
                          colors: [Color(0xffb9486b), Color(0xffe58c9b)],
                        ),
                      ),
                      child: const Row(
                        children: [
                          CircleAvatar(
                            backgroundColor: Color(0x44ffffff),
                            radius: 26,
                            child: Icon(
                              Icons.psychology_alt_outlined,
                              color: Colors.white,
                            ),
                          ),
                          SizedBox(width: 16),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Asistente de cerdos con IA',
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 18,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                                SizedBox(height: 5),
                                Text(
                                  'Consulta alimentación, sanidad y manejo porcino.',
                                  style: TextStyle(
                                    color: Colors.white,
                                    height: 1.3,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Icon(
                            Icons.chevron_right_rounded,
                            color: Colors.white,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 28),
                const Text(
                  'Nuestra galería',
                  style: TextStyle(
                    color: _ink,
                    fontSize: 23,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 6),
                const Text(
                  'Recuerdos de tus análisis y de la comunidad.',
                  style: TextStyle(color: Color(0xff836d77)),
                ),
                const SizedBox(height: 25),
                _GallerySection(
                  title: 'Tus fotos recientes',
                  subtitle:
                      'Tus imágenes son privadas hasta que decidas compartirlas.',
                  stream: _mine,
                  empty:
                      'Aún no tienes fotos guardadas. Realiza un análisis para comenzar.',
                ),
                const SizedBox(height: 28),
                _GallerySection(
                  title: 'Comunidad SmartSwine',
                  subtitle: 'Fotos que otros usuarios decidieron compartir.',
                  stream: _community,
                  empty: 'Todavía no hay fotos compartidas por la comunidad.',
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _GallerySection extends StatelessWidget {
  const _GallerySection({
    required this.title,
    required this.subtitle,
    required this.stream,
    required this.empty,
  });
  final String title, subtitle, empty;
  final Stream<QuerySnapshot<Map<String, dynamic>>> stream;
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(
        title,
        style: const TextStyle(
          color: _pink,
          fontSize: 20,
          fontWeight: FontWeight.w800,
        ),
      ),
      const SizedBox(height: 4),
      Text(
        subtitle,
        style: const TextStyle(color: Color(0xff836d77), fontSize: 13),
      ),
      const SizedBox(height: 12),
      StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: stream,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return const _GalleryMessage(
              'No se pudo cargar la galería. Revisa la conexión o la configuración de Firebase.',
            );
          }
          if (!snapshot.hasData) {
            return const SizedBox(
              height: 120,
              child: Center(child: CircularProgressIndicator(color: _pink)),
            );
          }
          final records =
              snapshot.data!.docs
                  .map(
                    (doc) => PredictionRecord.fromFirestore(doc.id, doc.data()),
                  )
                  .where((record) => record.imagePath != null)
                  .toList();
          if (records.isEmpty) return _GalleryMessage(empty);
          return SizedBox(
            height: 210,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: records.length,
              separatorBuilder: (_, __) => const SizedBox(width: 12),
              itemBuilder: (context, index) {
                final record = records[index];
                return SizedBox(
                  width: 240,
                  child: Material(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(20),
                    clipBehavior: Clip.antiAlias,
                    child: InkWell(
                      onTap:
                          () => Navigator.push(
                            context,
                            MaterialPageRoute<void>(
                              builder: (_) => DataPage(record: record),
                            ),
                          ),
                      child: Stack(
                        fit: StackFit.expand,
                        children: [
                          PredictionImage(record: record),
                          const DecoratedBox(
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                begin: Alignment.bottomCenter,
                                end: Alignment.center,
                                colors: [Colors.black87, Colors.transparent],
                              ),
                            ),
                          ),
                          Positioned(
                            left: 14,
                            bottom: 13,
                            right: 14,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  record.stageLabel,
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontWeight: FontWeight.w800,
                                    fontSize: 17,
                                  ),
                                ),
                                Text(
                                  record.dateLabel,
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
                  ),
                );
              },
            ),
          );
        },
      ),
    ],
  );
}

class _GalleryMessage extends StatelessWidget {
  const _GalleryMessage(this.message);
  final String message;
  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    padding: const EdgeInsets.all(20),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(18),
    ),
    child: Text(
      message,
      style: const TextStyle(color: Color(0xff836d77), height: 1.4),
    ),
  );
}
