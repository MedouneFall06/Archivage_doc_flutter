// ============================================================================
// FICHIER : lib/screens/document_list_screen.dart
// ============================================================================
//
// OBJECTIF :
// ----------
// Écran principal affichant la liste des documents archivés de l'utilisateur.
// Permet la navigation vers l'ajout, la modification et la suppression.
//
// ARCHITECTURE :
//   - Utilise Riverpod pour la gestion d'état
//   - Communique avec le Repository via un Provider
//   - Affiche les documents de l'utilisateur connecté uniquement
//
// ============================================================================

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:go_router/go_router.dart';

import '../models/document_model.dart';
import '../services/document_repository_mysql.dart';

// ============================================================================
// PROVIDERS
// ============================================================================

/// Provider du repository
final documentRepositoryProvider = Provider<DocumentRepositoryMysql>((ref) {
  return DocumentRepositoryMysql();
});

/// Provider de la liste des documents (FutureProvider)
final documentsProvider = FutureProvider<List<DocumentModel>>((ref) async {
  final repository = ref.watch(documentRepositoryProvider);
  return repository.fetchDocuments();
});

// ============================================================================
// SCREEN : DocumentListScreen
// ============================================================================
class DocumentListScreen extends ConsumerWidget {
  const DocumentListScreen({super.key});

  // ==========================================================================
  // MÉTHODE : Déconnexion
  // ==========================================================================
  Future<void> _signOut(BuildContext context) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Déconnexion'),
        content: const Text('Voulez-vous vraiment vous déconnecter ?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Annuler'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Déconnexion'),
          ),
        ],
      ),
    );

    if (confirm == true && context.mounted) {
      await FirebaseAuth.instance.signOut();
      if (context.mounted) {
        context.go('/login');
      }
    }
  }

  // ==========================================================================
  // MÉTHODE : Supprimer un document
  // ==========================================================================
  Future<void> _deleteDocument(
      BuildContext context,
      WidgetRef ref,
      DocumentModel document,
      ) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Confirmer la suppression'),
        content: Text('Voulez-vous supprimer "${document.titre}" ?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Annuler'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: const Text('Supprimer'),
          ),
        ],
      ),
    );

    if (confirm == true && context.mounted) {
      try {
        final repository = ref.read(documentRepositoryProvider);
        await repository.deleteDocument(document.id);

        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Document supprimé avec succès'),
              backgroundColor: Colors.green,
            ),
          );
          // Rafraîchir la liste
          ref.invalidate(documentsProvider);
        }
      } catch (e) {
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Erreur : $e'),
              backgroundColor: Colors.red,
            ),
          );
        }
      }
    }
  }

  // ==========================================================================
  // BUILD
  // ==========================================================================
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final documentsAsync = ref.watch(documentsProvider);
    final user = FirebaseAuth.instance.currentUser;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Mes Documents'),
        actions: [
          // Icône utilisateur avec email
          if (user != null)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8.0),
              child: Center(
                child: Text(
                  user.email ?? '',
                  style: const TextStyle(fontSize: 12),
                ),
              ),
            ),
          // Bouton déconnexion
          IconButton(
            icon: const Icon(Icons.logout),
            onPressed: () => _signOut(context),
            tooltip: 'Déconnexion',
          ),
        ],
      ),
      body: documentsAsync.when(
        // Chargement
        loading: () => const Center(child: CircularProgressIndicator()),

        // Erreur
        error: (error, stack) => Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.error_outline, size: 64, color: Colors.red),
              const SizedBox(height: 16),
              Text(
                'Erreur de chargement',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 8),
              Text(
                error.toString(),
                textAlign: TextAlign.center,
                style: const TextStyle(color: Colors.grey),
              ),
              const SizedBox(height: 16),
              ElevatedButton.icon(
                onPressed: () => ref.invalidate(documentsProvider),
                icon: const Icon(Icons.refresh),
                label: const Text('Réessayer'),
              ),
            ],
          ),
        ),

        // Données chargées
        data: (documents) {
          if (documents.isEmpty) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.folder_open,
                    size: 80,
                    color: Colors.grey[400],
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'Aucun document archivé',
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      color: Colors.grey[600],
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Appuyez sur + pour ajouter un document',
                    style: TextStyle(color: Colors.grey[500]),
                  ),
                ],
              ),
            );
          }

          return RefreshIndicator(
            onRefresh: () async {
              ref.invalidate(documentsProvider);
            },
            child: ListView.builder(
              itemCount: documents.length,
              padding: const EdgeInsets.all(8.0),
              itemBuilder: (context, index) {
                final document = documents[index];
                return Card(
                  margin: const EdgeInsets.symmetric(
                    horizontal: 8.0,
                    vertical: 4.0,
                  ),
                  child: ListTile(
                    leading: CircleAvatar(
                      child: Text(
                        document.titre.isNotEmpty
                            ? document.titre[0].toUpperCase()
                            : '?',
                      ),
                    ),
                    title: Text(
                      document.titre,
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                    subtitle: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const SizedBox(height: 4),
                        Text(
                          document.description,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Archivé le ${document.dateArchivage}',
                          style: TextStyle(
                            fontSize: 12,
                            color: Colors.grey[600],
                          ),
                        ),
                      ],
                    ),
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        // Bouton Modifier
                        IconButton(
                          icon: const Icon(Icons.edit, color: Colors.blue),
                          onPressed: () {
                            context.push('/edit-document', extra: document);
                          },
                          tooltip: 'Modifier',
                        ),
                        // Bouton Supprimer
                        IconButton(
                          icon: const Icon(Icons.delete, color: Colors.red),
                          onPressed: () {
                            _deleteDocument(context, ref, document);
                          },
                          tooltip: 'Supprimer',
                        ),
                      ],
                    ),
                    onTap: () {
                      // Ouvrir le fichier si disponible
                      if (document.fichierUrl.isNotEmpty) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text('Fichier : ${document.fichierUrl}'),
                          ),
                        );
                      }
                    },
                  ),
                );
              },
            ),
          );
        },
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () {
          context.push('/add-document');
        },
        icon: const Icon(Icons.add),
        label: const Text('Ajouter'),
      ),
    );
  }
}