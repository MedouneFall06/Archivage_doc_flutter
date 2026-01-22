import 'package:flutter/material.dart';

import '../models/document_model.dart';
import '../services/document_repository_mysql.dart';

class DocumentsScreen extends StatefulWidget {
  const DocumentsScreen({super.key});

  @override
  State<DocumentsScreen> createState() => _DocumentsScreenState();
}

class _DocumentsScreenState extends State<DocumentsScreen> {
  final DocumentRepositoryMysql _repository = DocumentRepositoryMysql();
  late Future<List<DocumentModel>> _documentsFuture;

  @override
  void initState() {
    super.initState();
    _documentsFuture = _repository.fetchDocuments();
  }

  Future<void> _refreshDocuments() async {
    setState(() {
      _documentsFuture = _repository.fetchDocuments();
    });
  }

  Future<void> _openDocumentForm({DocumentModel? document}) async {
    final titleController = TextEditingController(text: document?.titre ?? '');
    final descriptionController =
        TextEditingController(text: document?.description ?? '');
    final dateController =
        TextEditingController(text: document?.dateArchivage ?? '');
    final fileUrlController =
        TextEditingController(text: document?.fichierUrl ?? '');

    final formKey = GlobalKey<FormState>();

    final saved = await showDialog<bool>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: Text(
            document == null ? 'Ajouter un document' : 'Modifier le document',
          ),
          content: Form(
            key: formKey,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextFormField(
                    controller: titleController,
                    decoration: const InputDecoration(labelText: 'Titre'),
                    validator: (value) {
                      if (value == null || value.trim().isEmpty) {
                        return 'Le titre est obligatoire';
                      }
                      return null;
                    },
                  ),
                  TextFormField(
                    controller: descriptionController,
                    decoration:
                        const InputDecoration(labelText: 'Description'),
                    maxLines: 2,
                    validator: (value) {
                      if (value == null || value.trim().isEmpty) {
                        return 'La description est obligatoire';
                      }
                      return null;
                    },
                  ),
                  TextFormField(
                    controller: dateController,
                    decoration:
                        const InputDecoration(labelText: 'Date archivage'),
                    validator: (value) {
                      if (value == null || value.trim().isEmpty) {
                        return 'La date est obligatoire';
                      }
                      return null;
                    },
                  ),
                  TextFormField(
                    controller: fileUrlController,
                    decoration:
                        const InputDecoration(labelText: 'URL fichier'),
                    validator: (value) {
                      if (value == null || value.trim().isEmpty) {
                        return 'Le fichier est obligatoire';
                      }
                      return null;
                    },
                  ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: const Text('Annuler'),
            ),
            ElevatedButton(
              onPressed: () {
                if (formKey.currentState?.validate() ?? false) {
                  Navigator.of(context).pop(true);
                }
              },
              child: const Text('Enregistrer'),
            ),
          ],
        );
      },
    );

    if (saved != true) {
      return;
    }

    final payload = DocumentModel(
      id: document?.id ?? 0,
      titre: titleController.text.trim(),
      description: descriptionController.text.trim(),
      dateArchivage: dateController.text.trim(),
      fichierUrl: fileUrlController.text.trim(),
    );

    try {
      if (document == null) {
        await _repository.createDocument(payload);
        _showMessage('Document ajouté avec succès');
      } else {
        await _repository.updateDocument(payload);
        _showMessage('Document modifié avec succès');
      }
      await _refreshDocuments();
    } catch (error) {
      _showMessage('Erreur: ${error.toString()}');
    }
  }

  Future<void> _deleteDocument(DocumentModel document) async {
    final shouldDelete = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Supprimer le document'),
        content: Text('Supprimer "${document.titre}" ?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Annuler'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(context).pop(true),
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            child: const Text('Supprimer'),
          ),
        ],
      ),
    );

    if (shouldDelete != true) {
      return;
    }

    try {
      await _repository.deleteDocument(document.id);
      _showMessage('Document supprimé');
      await _refreshDocuments();
    } catch (error) {
      _showMessage('Erreur: ${error.toString()}');
    }
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Documents archivés'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _refreshDocuments,
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _openDocumentForm(),
        child: const Icon(Icons.add),
      ),
      body: FutureBuilder<List<DocumentModel>>(
        future: _documentsFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return Center(child: Text('Erreur: ${snapshot.error}'));
          }

          final documents = snapshot.data ?? [];
          if (documents.isEmpty) {
            return const Center(child: Text('Aucun document disponible'));
          }

          return RefreshIndicator(
            onRefresh: _refreshDocuments,
            child: ListView.separated(
              padding: const EdgeInsets.all(16),
              itemCount: documents.length,
              separatorBuilder: (_, __) => const SizedBox(height: 12),
              itemBuilder: (context, index) {
                final document = documents[index];
                return Card(
                  elevation: 2,
                  child: ListTile(
                    title: Text(document.titre),
                    subtitle: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const SizedBox(height: 4),
                        Text(document.description),
                        const SizedBox(height: 4),
                        Text('Date: ${document.dateArchivage}'),
                        Text('Fichier: ${document.fichierUrl}'),
                      ],
                    ),
                    trailing: Wrap(
                      spacing: 8,
                      children: [
                        IconButton(
                          icon: const Icon(Icons.edit),
                          onPressed: () =>
                              _openDocumentForm(document: document),
                        ),
                        IconButton(
                          icon: const Icon(Icons.delete),
                          color: Colors.red,
                          onPressed: () => _deleteDocument(document),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          );
        },
      ),
    );
  }
}
