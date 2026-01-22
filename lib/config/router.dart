// ============================================================================
// FICHIER : lib/config/router.dart
// ============================================================================
//
// Routeur central de l'application : GoRouter + Riverpod + Firebase Auth.
//
// Ce fichier est un élément STRATÉGIQUE de l'architecture :
//   - Il définit toutes les routes (/login, /documents, /add-document, /edit-document).
//   - Il applique une logique de redirection automatique basée sur l'état
//     d'authentification Firebase (utilisateur connecté ou non).
//   - Il se "rafraîchit" automatiquement dès que l'état d'auth change
//     (login, logout, expiration de session, etc.).
//
// Ce fichier est un excellent support de cours pour expliquer :
//   • la navigation déclarative avec GoRouter,
//   • l'intégration avec Riverpod,
//   • l'écoute des changements d'auth avec FirebaseAuth,
//   • la notion de "refreshListenable" et de garde de routes (route guarding).
//
// ============================================================================

import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:firebase_auth/firebase_auth.dart';

// Écrans de l'application
import '../screens/login_screen.dart';
import '../screens/document_list_screen.dart';
import '../screens/add_document_screen.dart';
import '../screens/edit_document_screen.dart';
import '../models/document_model.dart';

// ============================================================================
// PROVIDER : Auth State Changes
// ============================================================================
/// Provider qui écoute les changements d'état d'authentification Firebase.
/// Renvoie un Stream<User?> :
///   - null     → utilisateur non connecté
///   - User(...) → utilisateur connecté
///
/// Ce provider est utilisé par GoRouter pour rafraîchir automatiquement
/// la navigation lors d'un login/logout.
final authStateChangesProvider = StreamProvider<User?>((ref) {
  return FirebaseAuth.instance.authStateChanges();
});

// ============================================================================
// CLASSE : GoRouterRefreshStream
// ============================================================================
/// Classe utilitaire qui permet à GoRouter d'être notifié
/// à chaque changement sur un Stream (ici : le Stream<User?> de Firebase).
///
/// Principe :
///  - On écoute le stream (authStateChanges).
///  - À chaque événement, on appelle notifyListeners().
///  - GoRouter, via refreshListenable, relance la logique de redirect.
///
/// En d'autres termes, cette classe fait le lien entre :
///   • un Stream (Firebase Auth) → monde asynchrone,
///   • un ChangeNotifier (GoRouter) → monde des widgets.
///
/// Cela permet à GoRouter de re-évaluer la navigation dès que l'auth change.
class GoRouterRefreshStream extends ChangeNotifier {
  GoRouterRefreshStream(Stream<dynamic> stream) {
    // On transforme en Broadcast pour permettre plusieurs écoutes si besoin
    _sub = stream.asBroadcastStream().listen((_) {
      // Dès que le stream émet (login, logout, etc.) → on notifie
      notifyListeners();
    });
  }

  // Subscription au stream, pour pouvoir la fermer au dispose
  late final StreamSubscription<dynamic> _sub;

  @override
  void dispose() {
    _sub.cancel();
    super.dispose();
  }
}

// ============================================================================
// CLÉS DE NAVIGATION
// ============================================================================
/// Clé de navigation racine.
/// Utile si tu veux déclencher de la navigation globale
/// (dialogs, snackbars, etc.) sans contexte local.
final _rootNavigatorKey = GlobalKey<NavigatorState>();

// ============================================================================
// PROVIDER : Router
// ============================================================================
/// Provider central du routeur GoRouter.
/// On le lit dans main.dart avec :
///   final router = ref.watch(routerProvider);
///
/// Ce provider est la "porte d'entrée" de toute la logique de navigation.
/// Il combine :
///   - l'état d'authentification (Stream Firebase),
///   - Riverpod pour la réactivité,
///   - GoRouter pour la définition des routes et des redirections.
final routerProvider = Provider<GoRouter>((ref) {
  // 1. Suivi de l'état d'auth via le StreamProvider<User?>
  //    authStateChangesProvider renvoie un AsyncValue<User?> : loading / data / error.
  //
  // Cela permet de connaître le statut de l'utilisateur :
  //   - null     → utilisateur non connecté
  //   - User (...) → utilisateur connecté
  final authAsync = ref.watch(authStateChangesProvider);

  // 2. Récupération du Stream<User?> brut de Firebase.
  //    On l'utilise pour rafraîchir GoRouter via GoRouterRefreshStream.
  //
  // Ici, on ne s'intéresse pas à la valeur, mais aux ÉVÉNEMENTS
  // (connexion, déconnexion, etc.).
  final authStream = FirebaseAuth.instance.authStateChanges();

  // 3. Instanciation du "refreshListenable" qui notifie GoRouter
  //    à chaque changement d'état d'auth (login / logout).
  //
  // GoRouter écoute cet objet : dès qu'il notifie, redirect() est réévalué.
  final refreshListenable = GoRouterRefreshStream(authStream);

  // 4. S'assurer que la subscription au stream est bien fermée
  //    quand le provider est détruit (bonne hygiène mémoire).
  ref.onDispose(refreshListenable.dispose);

  // 5. Construction du routeur GoRouter
  return GoRouter(
    // Clé globale du Navigator
    navigatorKey: _rootNavigatorKey,

    // Route initiale (elle sera tout de suite surchargée par redirect
    // si l'utilisateur n'est pas connecté).
    initialLocation: '/documents',

    // Permet à GoRouter de re-évaluer redirect lorsque l'auth change.
    //
    // Sans ce paramètre, les changements d'auth n'auraient AUCUN impact
    // automatique sur la navigation.
    refreshListenable: refreshListenable,

    // ========================================================================
    // LOGIQUE DE REDIRECTION CENTRALISÉE (ROUTER GUARD)
    // ========================================================================
    // Cette fonction s'exécute avant chaque navigation pour vérifier
    // si l'utilisateur est autorisé à accéder à la route demandée.
    //
    redirect: (context, state) {
      // Tant que l'état d'auth est en cours de chargement,
      // on ne déclenche pas de redirection (splash implicite).
      //
      // Cela évite des comportements visuels étranges
      // pendant le démarrage de l'application.
      if (authAsync.isLoading) return null;

      // Si on a une erreur d'auth, on pourrait éventuellement
      // renvoyer vers une page d'erreur dédiée.
      // Ici, on redirige vers /login pour sécuriser.
      if (authAsync.hasError) {
        return '/login';
      }

      // Utilisateur Firebase connecté ?
      final isLoggedIn = authAsync.value != null;

      // Est-ce que la route courante est la page de login ?
      final isAtLogin = state.matchedLocation == '/login';

      // Cas 1 : utilisateur NON connecté → forcer /login
      // sauf si on y est déjà pour éviter une boucle.
      if (!isLoggedIn && !isAtLogin) {
        return '/login';
      }

      // Cas 2 : utilisateur connecté → interdire la page /login
      // (ex. il ne doit pas revenir sur l'écran de login une fois connecté).
      if (isLoggedIn && isAtLogin) {
        return '/documents';
      }

      // Pas de redirection dans les autres cas.
      // GoRouter laisse alors l'utilisateur accéder à la route demandée.
      return null;
    },

    // ========================================================================
    // DÉCLARATION DES ROUTES
    // ========================================================================
    routes: [
      // ----------------------------------------------------------------------
      // ROUTE : Login (publique)
      // ----------------------------------------------------------------------
      // Page de connexion/inscription Firebase Auth
      GoRoute(
        path: '/login',
        name: 'login',
        builder: (context, state) => const LoginScreen(),
      ),

      // ----------------------------------------------------------------------
      // ROUTE : Liste des documents (protégée)
      // ----------------------------------------------------------------------
      // Page principale accessible uniquement si connecté
      // grâce à la logique de redirect ci-dessus.
      GoRoute(
        path: '/documents',
        name: 'documents',
        builder: (context, state) => const DocumentListScreen(),
      ),

      // ----------------------------------------------------------------------
      // ROUTE : Ajouter un document (protégée)
      // ----------------------------------------------------------------------
      // Formulaire d'ajout de document avec upload de fichier
      GoRoute(
        path: '/add-document',
        name: 'add-document',
        builder: (context, state) => const AddDocumentScreen(),
      ),

      // ----------------------------------------------------------------------
      // ROUTE : Modifier un document (protégée)
      // ----------------------------------------------------------------------
      // Cette route reçoit un objet DocumentModel via le paramètre 'extra'
      GoRoute(
        path: '/edit-document',
        name: 'edit-document',
        builder: (context, state) {
          // Récupérer le document passé en paramètre
          final document = state.extra as DocumentModel?;

          // Validation : si aucun document n'est passé, retourner un écran d'erreur
          if (document == null) {
            return Scaffold(
              appBar: AppBar(title: const Text('Erreur')),
              body: Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(Icons.error_outline, size: 64, color: Colors.red),
                    const SizedBox(height: 16),
                    const Text(
                      'Aucun document sélectionné',
                      style: TextStyle(fontSize: 18, color: Colors.red),
                    ),
                    const SizedBox(height: 24),
                    ElevatedButton.icon(
                      onPressed: () => context.go('/documents'),
                      icon: const Icon(Icons.arrow_back),
                      label: const Text('Retour à la liste'),
                    ),
                  ],
                ),
              ),
            );
          }

          return EditDocumentScreen(document: document);
        },
      ),
    ],

    // ========================================================================
    // GESTION DES ERREURS DE NAVIGATION
    // ========================================================================
    // Cette fonction gère les erreurs de navigation (routes invalides, etc.)
    errorBuilder: (context, state) => Scaffold(
      appBar: AppBar(title: const Text('Page non trouvée')),
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.error_outline, size: 64, color: Colors.red),
            const SizedBox(height: 16),
            const Text(
              'Page non trouvée',
              style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            Text(
              'La route "${state.matchedLocation}" n\'existe pas',
              textAlign: TextAlign.center,
              style: const TextStyle(color: Colors.grey),
            ),
            const SizedBox(height: 24),
            ElevatedButton.icon(
              onPressed: () => context.go('/documents'),
              icon: const Icon(Icons.home),
              label: const Text('Retour à l\'accueil'),
            ),
          ],
        ),
      ),
    ),
  );
});