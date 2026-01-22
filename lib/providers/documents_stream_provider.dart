// ============================================================================
// FICHIER : lib/providers/documents_stream_provider.dart
// ============================================================================
//
// Même principe que incidentsStreamProvider.
// On simule du "temps réel" MySQL avec un polling toutes les 3 secondes.
//
// L’UI écoute ce Stream et se met à jour automatiquement.
//
// ============================================================================

import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/document_model.dart';
import '../services/document_repository_mysql.dart';


// Provider du repository MySQL
final documentRepositoryMySqlProvider =
Provider<DocumentRepositoryMysql>((ref) {
  return DocumentRepositoryMysql();
});


// StreamProvider avec polling
final documentsStreamProvider =
StreamProvider.autoDispose<List<DocumentModel>>((ref) {

  final repo = ref.read(documentRepositoryMySqlProvider);

  final controller = StreamController<List<DocumentModel>>();

  Future<void> load() async {
    try {
      final data = await repo.fetchDocuments();
      if (!controller.isClosed) {
        controller.add(data);
      }
    } catch (e, st) {
      if (!controller.isClosed) {
        controller.addError(e, st);
      }
    }
  }

  // premier chargement
  load();

  // polling toutes les 3 secondes
  final timer = Timer.periodic(
    const Duration(seconds: 3),
        (_) => load(),
  );

  // nettoyage auto
  ref.onDispose(() {
    timer.cancel();
    controller.close();
  });

  return controller.stream;
});
