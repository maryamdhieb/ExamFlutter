import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';

// Script pour créer un utilisateur admin
// Exécuter avec: flutter run -t lib/scripts/create_admin.dart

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

  print('🔧 Création de l\'utilisateur admin...');

  try {
    final auth = FirebaseAuth.instance;
    final firestore = FirebaseFirestore.instance;

    // Données de l'admin
    const email = 'admin@example.com';
    const password = 'admin123';
    const nom = 'Admin';
    const prenom = 'Système';

    // Créer l'utilisateur dans Firebase Auth
    UserCredential userCredential;
    try {
      userCredential = await auth.createUserWithEmailAndPassword(
        email: email,
        password: password,
      );
      print('✅ Compte Firebase Auth créé: ${userCredential.user!.uid}');
    } catch (e) {
      // Si l'utilisateur existe déjà, on le récupère
      print('⚠️ L\'utilisateur existe déjà dans Auth, connexion...');
      userCredential = await auth.signInWithEmailAndPassword(
        email: email,
        password: password,
      );
    }

    final userId = userCredential.user!.uid;

    // Créer ou mettre à jour l'utilisateur dans Firestore
    await firestore.collection('users').doc(userId).set({
      'email': email,
      'password': password,
      'nom': nom,
      'prenom': prenom,
      'telephone': '+216 99 999 999',
      'dateInscription': DateTime.now().toIso8601String(),
      'isAdmin': true, // ← Important: marquer comme admin
    });

    print('✅ Utilisateur admin créé dans Firestore');
    print('');
    print('📧 Email: $email');
    print('🔑 Mot de passe: $password');
    print('');
    print('🎉 Vous pouvez maintenant vous connecter avec ces identifiants !');
  } catch (e) {
    print('❌ Erreur: $e');
  }

  // Pas besoin d'interface, on quitte
  runApp(
    MaterialApp(
      home: Scaffold(
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.check_circle, color: Colors.green, size: 80),
              const SizedBox(height: 20),
              const Text(
                'Admin créé avec succès !',
                style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 10),
              const Text('Email: admin@example.com'),
              const Text('Mot de passe: admin123'),
            ],
          ),
        ),
      ),
    ),
  );
}
