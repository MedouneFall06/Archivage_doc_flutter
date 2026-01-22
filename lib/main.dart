// ============================================================================
// FICHIER : lib/main.dart
// ============================================================================
//
// Point d'entrée de l'application d'archivage de documents électroniques.
//
// ARCHITECTURE :
//   - Firebase (Authentication)
//   - Riverpod (Gestion d'état)
//   - GoRouter (Navigation avec Router Guard)
//   - PHP/MySQL (Backend CRUD)
//
// Ce fichier initialise :
//   1. Firebase (nécessaire pour l'authentification)
//   2. Riverpod (ProviderScope pour la gestion d'état)
//   3. GoRouter (routeur avec protection des routes)
//
// ============================================================================

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart'
    show defaultTargetPlatform, kIsWeb, TargetPlatform;

// Configuration Firebase (généré par FlutterFire CLI)
// Si vous n'avez pas encore ce fichier, exécutez :
// flutterfire configure
import 'firebase_options.dart';

// Routeur central avec Router Guard
import 'config/router.dart';

// ============================================================================
// FONCTION MAIN
// ============================================================================
void main() async {
  // 1. Initialiser les bindings Flutter
  //    Requis pour utiliser des fonctions async avant runApp()
  WidgetsFlutterBinding.ensureInitialized();

  // 2. Gérer le cas Linux (Firebase non supporté)
  if (!kIsWeb && defaultTargetPlatform == TargetPlatform.linux) {
    runApp(const UnsupportedPlatformApp());
    return;
  }

  // 3. Initialiser Firebase
  //    Nécessaire pour Firebase Auth, Firestore, etc.
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );

  // 4. Lancer l'application avec Riverpod
  //    ProviderScope est la racine de l'arbre Riverpod
  runApp(
    const ProviderScope(
      child: MyApp(),
    ),
  );
}

// ============================================================================
// WIDGET ROOT : MyApp
// ============================================================================
class UnsupportedPlatformApp extends StatelessWidget {
  const UnsupportedPlatformApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Archive Documents',
      home: Scaffold(
        appBar: AppBar(title: const Text('Plateforme non prise en charge')),
        body: const Center(
          child: Padding(
            padding: EdgeInsets.all(24),
            child: Text(
              'Firebase n\'est pas disponible sur Linux pour cette application. '
              'Lancez l\'app sur Android, iOS, Web ou Windows, ou exécutez '
              '`flutterfire configure --platforms=linux` pour générer une config Linux.',
              textAlign: TextAlign.center,
            ),
          ),
        ),
      ),
    );
  }
}

class MyApp extends ConsumerWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Récupérer le routeur depuis le provider
    // Le routeur gère automatiquement :
    //   - La redirection selon l'état d'authentification
    //   - Le rafraîchissement lors du login/logout
    final router = ref.watch(routerProvider);

    return MaterialApp.router(
      // Configuration du routeur
      routerConfig: router,

      // Configuration de l'application
      title: 'Archive Documents',
      debugShowCheckedModeBanner: false,

      // Thème de l'application
      theme: ThemeData(
        // Couleur primaire
        colorScheme: ColorScheme.fromSeed(
          seedColor: Colors.deepPurple,
          brightness: Brightness.light,
        ),

        // Style des cartes
        cardTheme: CardThemeData(
          elevation: 2,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),

        // Style des boutons
        elevatedButtonTheme: ElevatedButtonThemeData(
          style: ElevatedButton.styleFrom(
            padding: const EdgeInsets.symmetric(
              horizontal: 24,
              vertical: 12,
            ),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(8),
            ),
          ),
        ),

        // Style des champs de texte
        inputDecorationTheme: InputDecorationTheme(
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(8),
          ),
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 16,
            vertical: 12,
          ),
        ),

        // AppBar
        appBarTheme: const AppBarTheme(
          centerTitle: true,
          elevation: 0,
        ),

        // Utiliser Material 3
        useMaterial3: true,
      ),
    );
  }
}
