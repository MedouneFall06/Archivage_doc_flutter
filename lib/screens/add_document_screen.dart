// ============================================================================
// FICHIER : lib/screens/add_document_screen.dart
// ============================================================================
//
// OBJECTIF :
// ----------
// Écran permettant d'ajouter un nouveau document archivé.
// Upload de fichier optionnel.
//
// ARCHITECTURE :
//   - Utilise Riverpod pour accéder au Repository
//   - Gère l'upload de fichiers via multipart/form-data
//   - Valide les données avant soumission
//
// ============================================================================

import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:go_router/go_router.dart';
import 'package:file_picker/file_picker.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';

import '../services/api_config.dart';
import '../screens/document_list_screen.dart';

// ============================================================================
// SCREEN : AddDocumentScreen
// ============================================================================
class AddDocumentScreen extends ConsumerStatefulWidget {
  const AddDocumentScreen({super.key});

  @override
  ConsumerState<AddDocumentScreen> createState() => _AddDocumentScreenState();
}

class _AddDocumentScreenState extends ConsumerState<AddDocumentScreen> {
  final _formKey = GlobalKey<FormState>();
  final _titreController = TextEditingController();
  final _descriptionController = TextEditingController();

  File? _selectedFile;
  String? _fileName;
  bool _isLoading = false;

  @override
  void dispose() {
    _titreController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  // ==========================================================================
  // MÉTHODE : Sélectionner un fichier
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
  // MÉTHODE : Soumettre le formulaire
  // ==========================================================================
  Future<void> _submitForm() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isLoading = true);

    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) {
        throw Exception('Utilisateur non connecté');
      }

      // Créer la requête multipart
      final request = http.MultipartRequest(
        'POST',
        Uri.parse(ApiConfig.createDocumentUrl()),
      );

      // Ajouter les champs texte
      request.fields['titre'] = _titreController.text.trim();
      request.fields['description'] = _descriptionController.text.trim();
      request.fields['user_id'] = user.uid;

      // Ajouter le fichier si sélectionné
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
                content: Text('Document ajouté avec succès'),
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
        title: const Text('Ajouter un document'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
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

              // Sélection de fichier
              Card(
                child: ListTile(
                  leading: const Icon(Icons.attach_file),
                  title: Text(
                    _fileName ?? 'Aucun fichier sélectionné',
                    style: TextStyle(
                      color: _fileName != null ? Colors.black : Colors.grey,
                    ),
                  ),
                  subtitle: const Text('Formats: PDF, DOC, Images, Excel'),
                  trailing: IconButton(
                    icon: const Icon(Icons.folder_open),
                    onPressed: _pickFile,
                  ),
                  onTap: _pickFile,
                ),
              ),
              const SizedBox(height: 24),

              // Bouton Soumettre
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
                label: Text(_isLoading ? 'Enregistrement...' : 'Enregistrer'),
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