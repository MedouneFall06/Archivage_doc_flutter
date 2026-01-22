// ============================================================================
// FICHIER : lib/repositories/document_repository.dart
// ============================================================================
//
// OBJECTIF DE CE FICHIER :
// ------------------------
// Cette classe contient TOUTE la logique métier liée aux DOCUMENTS.
//
// Elle agit comme une couche intermédiaire entre :
//
//   • Les Providers Riverpod (UI)
//   • Le service MySQL (API PHP CRUD)
//
// Aucun widget Flutter ne doit appeler directement les scripts PHP.
// Toute la communication passe par ce Repository.
//
// Cette approche garantit :
// ✓ séparation frontend / backend
// ✓ code testable
// ✓ architecture professionnelle (comme le projet Incident)
//
// ============================================================================

// -----------------------------------------------------------------------------
// Importations nécessaires
// -----------------------------------------------------------------------------
import '../models/document_model.dart';
import '../services/document_repository_mysql.dart';

// ============================================================================
// CLASSE PRINCIPALE : DocumentRepository
// ============================================================================
class DocumentRepository {
  // ---------------------------------------------------------------------------
  // Service MySQL (API PHP)
  // ---------------------------------------------------------------------------
  final DocumentRepositoryMysql _mysqlService = DocumentRepositoryMysql();

  // ==========================================================================
  // READ : Récupérer tous les documents
  // ==========================================================================
  Future<List<DocumentModel>> getAllDocuments() async {
    return await _mysqlService.fetchDocuments();
  }

  // ==========================================================================
  // CREATE : Ajouter un nouveau document
  // ==========================================================================
  Future<void> addDocument({
    required String titre,
    required String description,
    required String fichierUrl,
  }) async {
    final document = DocumentModel(
      id: 0, // AUTO_INCREMENT côté MySQL
      titre: titre.trim(),
      description: description.trim(),
      fichierUrl: fichierUrl.trim(),
      dateArchivage: '',
    );

    await _mysqlService.createDocument(document);
  }

  // ==========================================================================
  // UPDATE : Modifier un document existant
  // ==========================================================================
  Future<void> updateDocument({
    required int id,
    required String titre,
    required String description,
    required String fichierUrl,
  }) async {
    final document = DocumentModel(
      id: id,
      titre: titre.trim(),
      description: description.trim(),
      fichierUrl: fichierUrl.trim(),
      dateArchivage: '',
    );

    await _mysqlService.updateDocument(document);
  }

  // ==========================================================================
  // DELETE : Supprimer un document
  // ==========================================================================
  Future<void> deleteDocument(int id) async {
    await _mysqlService.deleteDocument(id);
  }
}
