import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'pages/login.page.dart';
import 'pages/dashboard.page.dart';
import 'pages/admin.page.dart';
import 'services/database.service.dart';
import 'models/user.model.dart' as models;

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Initialiser Firebase
  await Firebase.initializeApp(
    options: const FirebaseOptions(
      apiKey: 'AIzaSyAwlut0wAiSCVCG2IXKr0SMgZGau8qU5Ao',
      appId: '1:384201456113:web:813a28c04e66be3e75ec50',
      messagingSenderId: '384201456113',
      projectId: 'exam-location-vehicules-f972b',
      storageBucket: 'exam-location-vehicules-f972b.firebasestorage.app',
    ),
  );

  // Déconnecter l'utilisateur au démarrage pour éviter les problèmes
  await FirebaseAuth.instance.signOut();

  runApp(const MyApp());

  // Initialiser le service de base de données en arrière-plan
  DatabaseService.instance.init().catchError((e) {
    print('Erreur init database: $e');
  });
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Location Véhicules',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF1E88E5),
          primary: const Color(0xFF1E88E5),
        ),
        useMaterial3: true,
      ),
      home: const AuthWrapper(),
    );
  }
}

// Widget qui vérifie l'état d'authentification
class AuthWrapper extends StatefulWidget {
  const AuthWrapper({super.key});

  @override
  State<AuthWrapper> createState() => _AuthWrapperState();
}

class _AuthWrapperState extends State<AuthWrapper> {
  @override
  Widget build(BuildContext context) {
    return StreamBuilder<User?>(
      stream: FirebaseAuth.instance.authStateChanges(),
      builder: (context, snapshot) {
        print('AuthWrapper - ConnectionState: ${snapshot.connectionState}');
        print('AuthWrapper - HasData: ${snapshot.hasData}');
        print('AuthWrapper - User: ${snapshot.data?.email}');

        // En attente de la vérification
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(
            body: Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  CircularProgressIndicator(),
                  SizedBox(height: 16),
                  Text('Chargement...'),
                ],
              ),
            ),
          );
        }

        // Utilisateur connecté
        if (snapshot.hasData && snapshot.data != null) {
          print('Utilisateur détecté: ${snapshot.data!.email}');
          return FutureBuilder<models.User?>(
            future: DatabaseService.instance
                .getUserById(snapshot.data!.uid)
                .timeout(
                  const Duration(seconds: 10),
                  onTimeout: () {
                    print('Timeout lors du chargement de l\'utilisateur');
                    return null;
                  },
                ),
            builder: (context, userSnapshot) {
              print(
                'UserSnapshot - ConnectionState: ${userSnapshot.connectionState}',
              );
              print('UserSnapshot - HasData: ${userSnapshot.hasData}');

              if (userSnapshot.connectionState == ConnectionState.waiting) {
                return const Scaffold(
                  body: Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        CircularProgressIndicator(),
                        SizedBox(height: 16),
                        Text('Chargement du profil...'),
                      ],
                    ),
                  ),
                );
              }

              if (userSnapshot.hasError) {
                print('Erreur lors du chargement: ${userSnapshot.error}');
                return Scaffold(
                  body: Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(Icons.error, size: 48, color: Colors.red),
                        const SizedBox(height: 16),
                        Text('Erreur: ${userSnapshot.error}'),
                        const SizedBox(height: 16),
                        ElevatedButton(
                          onPressed: () async {
                            await FirebaseAuth.instance.signOut();
                          },
                          child: const Text('Retour au login'),
                        ),
                      ],
                    ),
                  ),
                );
              }

              if (userSnapshot.hasData && userSnapshot.data != null) {
                print(
                  'Redirection vers Dashboard pour: ${userSnapshot.data!.email}',
                );
                // Rediriger vers la page admin si l'utilisateur est admin
                if (userSnapshot.data!.isAdmin) {
                  return AdminPage(currentUser: userSnapshot.data!);
                }
                return DashboardPage(currentUser: userSnapshot.data!);
              }

              // Si on ne trouve pas l'utilisateur, retour au login
              print('Utilisateur non trouvé dans Firestore');
              WidgetsBinding.instance.addPostFrameCallback((_) async {
                await FirebaseAuth.instance.signOut();
              });
              return const LoginPage();
            },
          );
        }

        // Utilisateur non connecté
        print('Aucun utilisateur connecté - Redirection vers Login');
        return const LoginPage();
      },
    );
  }
}
