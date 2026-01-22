// ============================================================================
// FICHIER : lib/services/document_repository_mysql.dart
// ============================================================================
//
// OBJECTIF :
// ----------
// Assurer la communication HTTP entre Flutter et les scripts PHP CRUD
// pour la gestion des documents archivés.
//
// Ce fichier NE contient AUCUNE logique UI ni Riverpod.
// Il est uniquement responsable des appels API.
//
// ============================================================================

import 'dart:convert';
import 'package:http/http.dart' as http;

import '../models/document_model.dart';
import 'api_config.dart';

// ============================================================================
// CLASSE : DocumentRepositoryMysql
// ============================================================================
//
// Cette classe appelle :
//  - read_document.php
//  - create_document.php
//  - update_document.php
//  - delete_document.php
//
// ============================================================================
class DocumentRepositoryMysql {
  final String _baseUrl = ApiConfig.baseUrl;

  // ==========================================================================
  // READ : Récupérer tous les documents
  // ==========================================================================
  Future<List<DocumentModel>> fetchDocuments() async {
    final response =
    await http.get(Uri.parse('$_baseUrl/read_document.php'));

    if (response.statusCode != 200) {
      throw Exception('Erreur lors du chargement des documents');
    }

    final List data = json.decode(response.body);
    return data.map((json) => DocumentModel.fromJson(json)).toList();
  }

  // ==========================================================================
  // CREATE : Ajouter un document
  // ==========================================================================
  Future<void> createDocument(DocumentModel document) async {
    final response = await http.post(
      Uri.parse('$_baseUrl/create_document.php'),
      headers: {'Content-Type': 'application/json'},
      body: json.encode(document.toJson()),
    );

    if (response.statusCode != 200) {
      throw Exception('Erreur lors de l\'ajout du document');
    }
  }

  // ==========================================================================
  // UPDATE : Modifier un document
  // ==========================================================================
  Future<void> updateDocument(DocumentModel document) async {
    final response = await http.post(
      Uri.parse('$_baseUrl/update_document.php'),
      headers: {'Content-Type': 'application/json'},
      body: json.encode(document.toJson()),
    );

    if (response.statusCode != 200) {
      throw Exception('Erreur lors de la modification du document');
    }
  }

  // ==========================================================================
  // DELETE : Supprimer un document
  // ==========================================================================
  Future<void> deleteDocument(int id) async {
    final response = await http.post(
      Uri.parse('$_baseUrl/delete_document.php'),
      headers: {'Content-Type': 'application/json'},
      body: json.encode({'id': id}),
    );

    if (response.statusCode != 200) {
      throw Exception('Erreur lors de la suppression du document');
    }
  }
}
