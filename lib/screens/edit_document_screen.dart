// ============================================================================
// FICHIER : lib/screens/edit_document_screen.dart
// ============================================================================
//
// OBJECTIF :
// ----------
// Écran permettant de modifier un document existant.
// Upload d'un nouveau fichier optionnel (remplace l'ancien).
//
// ARCHITECTURE :
//   - Reçoit le DocumentModel via GoRouter extra
//   - Utilise Riverpod pour accéder au Repository
//   - Gère l'upload de fichiers via multipart/form-data
//
// ============================================================================

import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:file_picker/file_picker.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';

import '../models/document_model.dart';
import '../services/api_config.dart';
import '../screens/document_list_screen.dart';

// ============================================================================
// SCREEN : EditDocumentScreen
// ============================================================================
class EditDocumentScreen extends ConsumerStatefulWidget {
  final DocumentModel document;

  const EditDocumentScreen({
    super.key,
    required this.document,
  });

  @override
  ConsumerState<EditDocumentScreen> createState() => _EditDocumentScreenState();
}

class _EditDocumentScreenState extends ConsumerState<EditDocumentScreen> {
  final _formKey = GlobalKey<FormState>();
  late TextEditingController _titreController;
  late TextEditingController _descriptionController;

  File? _selectedFile;
  String? _fileName;
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _titreController = TextEditingController(text: widget.document.titre);
    _descriptionController = TextEditingController(text: widget.document.description);

    // Nom du fichier existant si présent
    if (widget.document.fichierUrl.isNotEmpty) {
      _fileName = widget.document.fichierUrl.split('/').last;
    }
  }

  @override
  void dispose() {
    _titreController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  // ==========================================================================
  // MÉTHODE : Sélectionner un nouveau fichier
  // ==========================================================================
  Future<void> _pickFile() async {
    try {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['pdf', 'doc', 'docx', 'jpg', 'jpeg', 'png', 'txt', 'xlsx', 'xls'],
      );

      if (result != null && result.files.single.path != null) {
        setState(() {
          _selectedFile = File(result.files.single.path!);
          _fileName = result.files.single.name;
        });
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Erreur lors de la sélection du fichier : $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  // ==========================================================================
  // MÉTHODE : Soumettre la modification
  // ==========================================================================
  Future<void> _submitForm() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isLoading = true);

    try {
      // Créer la requête multipart
      final request = http.MultipartRequest(
        'POST',
        Uri.parse(ApiConfig.updateDocumentUrl()),
      );

      // Ajouter les champs
      request.fields['id'] = widget.document.id.toString();
      request.fields['titre'] = _titreController.text.trim();
      request.fields['description'] = _descriptionController.text.trim();

      // Ajouter le nouveau fichier si sélectionné
      if (_selectedFile != null) {
        request.files.add(
          await http.MultipartFile.fromPath(
            'fichier',
            _selectedFile!.path,
          ),
        );
      }

      // Envoyer la requête
      final streamedResponse = await request.send();
      final response = await http.Response.fromStream(streamedResponse);

      if (response.statusCode == 200) {
        final data = json.decode(response.body);

        if (data['ok'] == true) {
          if (mounted) {
            // Invalider le provider pour rafraîchir la liste
            ref.invalidate(documentsProvider);

            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text('Document modifié avec succès'),
                backgroundColor: Colors.green,
              ),
            );
            context.pop();
          }
        } else {
          throw Exception(data['message'] ?? 'Erreur inconnue');
        }
      } else {
        throw Exception('Erreur serveur: ${response.statusCode}');
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Erreur : $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  // ==========================================================================
  // BUILD
  // ==========================================================================
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Modifier le document'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Info document
              Card(
                color: Colors.blue[50],
                child: Padding(
                  padding: const EdgeInsets.all(12.0),
                  child: Row(
                    children: [
                      const Icon(Icons.info_outline, color: Colors.blue),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          'Document ID: ${widget.document.id}\nArchivé le: ${widget.document.dateArchivage}',
                          style: const TextStyle(fontSize: 12),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),

              // Champ Titre
              TextFormField(
                controller: _titreController,
                decoration: const InputDecoration(
                  labelText: 'Titre du document',
                  prefixIcon: Icon(Icons.title),
                  border: OutlineInputBorder(),
                ),
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Le titre est requis';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),

              // Champ Description
              TextFormField(
                controller: _descriptionController,
                maxLines: 5,
                decoration: const InputDecoration(
                  labelText: 'Description',
                  prefixIcon: Icon(Icons.description),
                  border: OutlineInputBorder(),
                  alignLabelWithHint: true,
                ),
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'La description est requise';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),

              // Fichier actuel / nouveau
              Card(
                child: Column(
                  children: [
                    ListTile(
                      leading: const Icon(Icons.insert_drive_file),
                      title: const Text('Fichier actuel'),
                      subtitle: Text(
                        widget.document.fichierUrl.isNotEmpty
                            ? widget.document.fichierUrl.split('/').last
                            : 'Aucun fichier',
                        style: TextStyle(
                          color: widget.document.fichierUrl.isNotEmpty
                              ? Colors.black
                              : Colors.grey,
                        ),
                      ),
                    ),
                    const Divider(height: 1),
                    ListTile(
                      leading: const Icon(Icons.attach_file),
                      title: Text(
                        _selectedFile != null
                            ? 'Nouveau: $_fileName'
                            : 'Remplacer le fichier (optionnel)',
                        style: TextStyle(
                          color: _selectedFile != null ? Colors.blue : Colors.grey,
                        ),
                      ),
                      subtitle: const Text('Formats: PDF, DOC, Images, Excel'),
                      trailing: IconButton(
                        icon: const Icon(Icons.folder_open),
                        onPressed: _pickFile,
                      ),
                      onTap: _pickFile,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),

              // Bouton Enregistrer
              ElevatedButton.icon(
                onPressed: _isLoading ? null : _submitForm,
                icon: _isLoading
                    ? const SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                  ),
                )
                    : const Icon(Icons.save),
                label: Text(_isLoading ? 'Enregistrement...' : 'Enregistrer les modifications'),
                style: ElevatedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 16),
                ),
              ),
              const SizedBox(height: 12),

              // Bouton Annuler
              OutlinedButton.icon(
                onPressed: _isLoading ? null : () => context.pop(),
                icon: const Icon(Icons.cancel),
                label: const Text('Annuler'),
                style: OutlinedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 16),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}