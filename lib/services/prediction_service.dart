import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import '../models/prediction_record.dart';

class PredictionService {
  PredictionService({
    FirebaseFirestore? firestore,
    FirebaseStorage? storage,
    FirebaseAuth? auth,
  }) : _firestore = firestore ?? FirebaseFirestore.instance,
       _storage = storage ?? FirebaseStorage.instance,
       _auth = auth ?? FirebaseAuth.instance;

  static const maxImageBytes = 12 * 1024 * 1024;
  final FirebaseFirestore _firestore;
  final FirebaseStorage _storage;
  final FirebaseAuth _auth;

  String get _uid =>
      _auth.currentUser?.uid ??
      (throw StateError('Inicia sesión para continuar.'));
  CollectionReference<Map<String, dynamic>> get _logs =>
      _firestore.collection('prediction_logs');

  Stream<QuerySnapshot<Map<String, dynamic>>> myPredictions({int? limit}) {
    Query<Map<String, dynamic>> query = _logs
        .where('user_id', isEqualTo: _uid)
        .orderBy('timestamp', descending: true);
    if (limit != null) query = query.limit(limit);
    return query.snapshots();
  }

  Stream<QuerySnapshot<Map<String, dynamic>>> sharedPredictions() =>
      _logs
          .where('shared', isEqualTo: true)
          .orderBy('timestamp', descending: true)
          .snapshots();

  Future<void> save({
    required String stage,
    required double confidence,
    required Uint8List image,
    String? contentType,
  }) async {
    if (image.isEmpty || image.length > maxImageBytes) {
      throw StateError('La imagen debe pesar menos de 12 MB.');
    }
    final uid = _uid;
    final doc = _logs.doc();
    final ref = _storage.ref('prediction_images/$uid/${doc.id}');
    var uploaded = false;
    try {
      await ref.putData(
        image,
        SettableMetadata(
          contentType:
              contentType != null && contentType.startsWith('image/')
                  ? contentType
                  : 'image/jpeg',
        ),
      );
      uploaded = true;
      await doc.set({
        'user_id': uid,
        'stage_predicted': stage,
        if (confidence.isFinite && confidence >= 0 && confidence <= 1)
          'confidence': confidence,
        'timestamp': FieldValue.serverTimestamp(),
        'image_path': ref.fullPath,
        'shared': false,
      });
    } catch (_) {
      if (uploaded) {
        try {
          await ref.delete();
        } catch (_) {
          /* La limpieza puede requerir intervención administrativa. */
        }
      }
      rethrow;
    }
  }

  Future<Uint8List?> loadImage(PredictionRecord record) async {
    if (record.imagePath == null) return null;
    final path =
        record.userId == _uid
            ? record.imagePath!
            : 'shared_prediction_images/${record.userId}/${record.id}';
    // La implementación web de getData() usa un enlace de descarga persistente.
    // Pedimos los bytes con el token de sesión para respetar las reglas al leer.
    if (kIsWeb) {
      final token = await _auth.currentUser?.getIdToken();
      if (token == null) throw StateError('Inicia sesión para ver las fotos.');
      final bucket = _storage.bucket;
      final url = Uri.parse(
        'https://firebasestorage.googleapis.com/v0/b/${Uri.encodeComponent(bucket)}/o/${Uri.encodeComponent(path)}?alt=media',
      );
      final response = await http.get(
        url,
        headers: {'Authorization': 'Firebase $token'},
      );
      if (response.statusCode != 200 ||
          response.bodyBytes.length > maxImageBytes) {
        throw StateError('No se pudo cargar la imagen.');
      }
      return response.bodyBytes;
    }
    return _storage.ref(path).getData(maxImageBytes);
  }

  Future<void> setShared(PredictionRecord record, bool shared) async {
    if (record.userId != _uid) {
      throw StateError('Solo el propietario puede compartir esta foto.');
    }
    if (shared && record.imagePath == null) {
      throw StateError('Este registro no tiene una foto guardada.');
    }
    final publicRef = _storage.ref(
      'shared_prediction_images/$_uid/${record.id}',
    );
    if (shared) {
      final bytes = await loadImage(record);
      if (bytes == null) throw StateError('No se encontró la imagen.');
      final metadata = await _storage.ref(record.imagePath!).getMetadata();
      await publicRef.putData(
        bytes,
        SettableMetadata(contentType: metadata.contentType ?? 'image/jpeg'),
      );
      try {
        await _logs.doc(record.id).update({'shared': true});
      } catch (_) {
        try {
          await publicRef.delete();
        } catch (_) {
          /* Requiere limpieza administrativa. */
        }
        rethrow;
      }
    } else {
      await _deleteIfPresent(publicRef);
      await _logs.doc(record.id).update({'shared': false});
    }
  }

  Future<void> _deleteIfPresent(Reference ref) async {
    try {
      await ref.delete();
    } on FirebaseException catch (e) {
      if (e.code != 'object-not-found') rethrow;
    }
  }

  Future<void> delete(PredictionRecord record) async {
    if (record.userId != _uid) {
      throw StateError('Solo el propietario puede borrar este registro.');
    }
    final doc = _logs.doc(record.id);
    // Elimina la copia compartida primero para invalidar sus enlaces de descarga.
    await _deleteIfPresent(
      _storage.ref('shared_prediction_images/$_uid/${record.id}'),
    );
    await doc.update({'shared': false});
    if (record.imagePath != null) {
      await _deleteIfPresent(_storage.ref(record.imagePath));
    }
    await doc.delete();
  }
}
