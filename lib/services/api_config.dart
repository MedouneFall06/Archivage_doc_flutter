// ============================================================================
// FICHIER : lib/services/api_config.dart
// ============================================================================
//
// Ce fichier définit **toutes les URLs de l'API PHP / MySQL** pour l'application
// d'archivage de documents électroniques.
//
// OBJECTIF :
//   - Centraliser toutes les adresses du backend PHP,
//   - Éviter la duplication des URLs dans le code Flutter,
//   - Faciliter la maintenance (changement d'URL → modification unique),
//   - Structurer une architecture API propre et évolutive.
//
// ENVIRONNEMENTS RÉSEAU :
//   • Android Emulator (AVD) :
//       http://10.0.2.2/api  ou  http://10.0.2.2:8888/api (MAMP)
//
//   • iOS Simulator :
//       http://127.0.0.1/api  ou  http://127.0.0.1:8888/api (MAMP)
//
//   • Appareil physique (même réseau WiFi) :
//       http://192.168.X.X/api  (IP locale du PC)
//
//   • Production (serveur distant) :
//       https://votre-domaine.com/api
//
// ============================================================================

class ApiConfig {
  // ==========================================================================
  // 1. URL DE BASE (baseUrl)
  // ==========================================================================
  //
  // IMPORTANT : Adaptez cette URL selon votre environnement :
  //
  //   → XAMPP (Windows/Mac/Linux) :
  //       http://10.0.2.2/api                    (Android Emulator)
  //       http://127.0.0.1/api                   (iOS Simulator)
  //
  //   → MAMP (Mac) :
  //       http://10.0.2.2:8888/api               (Android Emulator)
  //       http://127.0.0.1:8888/api              (iOS Simulator)
  //
  //   → Appareil physique :
  //       http://192.168.1.X/api                 (remplacer X par votre IP)
  //       http://192.168.1.X:8888/api            (si MAMP)
  //
  //   → Production :
  //       https://votre-domaine.com/api
  //
  // Pour trouver votre IP locale :
  //   - Windows : cmd → ipconfig
  //   - Mac/Linux : terminal → ifconfig ou ip addr
  //
  static const String baseUrl = 'http://192.168.1.10/Backend_archivage';

  // ==========================================================================
  // 2. ENDPOINTS API CRUD : Construction des URLs complètes
  // ==========================================================================
  //
  // Chaque méthode retourne l'URL complète vers un fichier PHP spécifique.
  //
  // AVANTAGE pédagogique :
  //   - Une seule modification de baseUrl met à jour toutes les URLs,
  //   - Code plus propre et maintenable,
  //   - Facilite le passage de développement → production.
  //

  /// Endpoint pour créer un document.
  /// Côté serveur : fichier PHP "create_document.php".
  ///
  /// Utilisation côté Flutter :
  ///   final url = ApiConfig.createDocumentUrl();
  ///   http.post(Uri.parse(url), body: formData);
  ///
  /// Méthode HTTP : POST
  /// Paramètres attendus : titre, description, user_id, fichier (optionnel)
  ///
  static String createDocumentUrl() => '$baseUrl/create_document.php';

  /// Endpoint pour lire tous les documents ou un document spécifique.
  /// Côté serveur : fichier "read_documents.php".
  ///
  /// Utilisation côté Flutter :
  ///   // Tous les documents
  ///   final url = ApiConfig.readDocumentsUrl();
  ///   http.get(Uri.parse(url));
  ///
  ///   // Documents d'un utilisateur spécifique
  ///   final url = ApiConfig.readDocumentsUrl(userId: 'firebase_uid_123');
  ///   http.get(Uri.parse(url));
  ///
  ///   // Un document spécifique
  ///   final url = ApiConfig.readDocumentsUrl(documentId: 5);
  ///   http.get(Uri.parse(url));
  ///
  /// Méthode HTTP : GET
  /// Paramètres optionnels : id, user_id, search
  ///
  static String readDocumentsUrl({int? documentId, String? userId, String? search}) {
    String url = '$baseUrl/read_document.php';
    List<String> params = [];

    if (documentId != null) {
      params.add('id=$documentId');
    }
    if (userId != null && userId.isNotEmpty) {
      params.add('user_id=$userId');
    }
    if (search != null && search.isNotEmpty) {
      params.add('search=$search');
    }

    if (params.isNotEmpty) {
      url += '?${params.join('&')}';
    }

    return url;
  }

  /// Endpoint pour mettre à jour un document.
  /// Côté serveur : fichier "update_document.php".
  ///
  /// Utilisation côté Flutter :
  ///   final url = ApiConfig.updateDocumentUrl();
  ///   http.post(Uri.parse(url), body: formData);
  ///
  /// Méthode HTTP : POST
  /// Paramètres attendus : id, titre (opt), description (opt), fichier (opt)
  ///
  static String updateDocumentUrl() => '$baseUrl/update_document.php';

  /// Endpoint pour supprimer un document.
  /// Côté serveur : fichier "delete_document.php".
  ///
  /// Utilisation côté Flutter :
  ///   final url = ApiConfig.deleteDocumentUrl();
  ///   http.post(Uri.parse(url), body: {'id': '5'});
  ///
  /// Méthode HTTP : POST
  /// Paramètres attendus : id
  ///
  static String deleteDocumentUrl() => '$baseUrl/delete_document.php';

  // ==========================================================================
  // 3. MÉTHODES UTILITAIRES (optionnel)
  // ==========================================================================

  /// Vérifie si l'URL de base est configurée pour la production.
  static bool isProduction() => baseUrl.startsWith('https://');

  /// Vérifie si l'URL de base est configurée pour le développement local.
  static bool isDevelopment() => baseUrl.contains('localhost') ||
      baseUrl.contains('127.0.0.1') ||
      baseUrl.contains('10.0.2.2') ||
      baseUrl.contains('192.168.');

  /// Retourne le nom de l'environnement actuel (utile pour le debug).
  static String getEnvironment() {
    if (isProduction()) return 'Production';
    if (isDevelopment()) return 'Development';
    return 'Unknown';
  }
}