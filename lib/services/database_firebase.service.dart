import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart' as auth;
import '../models/user.model.dart';
import '../models/vehicle.model.dart';
import '../models/location.model.dart';

class DatabaseService {
  static final DatabaseService instance = DatabaseService._internal();
  DatabaseService._internal();

  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final auth.FirebaseAuth _auth = auth.FirebaseAuth.instance;

  // Utilisateur actuellement connecté
  User? currentUser;

  // Collections Firestore
  static const String _usersCollection = 'users';
  static const String _vehiclesCollection = 'vehicles';
  static const String _locationsCollection = 'locations';

  // Initialisation de Firebase (appelé dans main.dart)
  Future<void> init() async {
    print('Firebase Firestore initialisé');
    await _insertInitialData();
  }

  // Insérer des données initiales si nécessaire
  Future<void> _insertInitialData() async {
    try {
      // Vérifier si des utilisateurs existent déjà
      final usersSnapshot = await _firestore
          .collection(_usersCollection)
          .limit(1)
          .get();

      if (usersSnapshot.docs.isEmpty) {
        print('Insertion des données initiales...');

        // Créer un utilisateur test avec Firebase Authentication
        try {
          final userCredential = await _auth.createUserWithEmailAndPassword(
            email: 'test@example.com',
            password: 'test123',
          );

          // Ajouter les informations supplémentaires dans Firestore
          await _firestore
              .collection(_usersCollection)
              .doc(userCredential.user!.uid)
              .set({
                'email': 'test@example.com',
                'nom': 'Utilisateur',
                'prenom': 'Test',
              });

          print('Utilisateur test créé avec succès');
        } catch (e) {
          // Si l'utilisateur existe déjà, on continue
          print('Utilisateur test existe déjà ou erreur: $e');
        }

        // Insérer les véhicules
        final vehicles = [
          {
            'nom': 'Toyota Corolla',
            'type': 'voiture',
            'prixParJour': 350.0,
            'nombrePlaces': 5,
            'transmission': 'Automatique',
            'disponible': true,
            'description':
                'Berline confortable et économique, idéale pour les trajets urbains et les longues distances.',
          },
          {
            'nom': 'Honda CBR 600',
            'type': 'moto',
            'prixParJour': 200.0,
            'nombrePlaces': 2,
            'transmission': 'Manuelle',
            'disponible': true,
            'description':
                'Moto sportive performante, parfaite pour les amateurs de sensations fortes.',
          },
          {
            'nom': 'Mercedes Sprinter',
            'type': 'utilitaire',
            'prixParJour': 500.0,
            'nombrePlaces': 3,
            'transmission': 'Manuelle',
            'disponible': true,
            'description':
                'Utilitaire spacieux avec grande capacité de chargement, idéal pour les déménagements.',
          },
          {
            'nom': 'Volvo Bus',
            'type': 'bus',
            'prixParJour': 800.0,
            'nombrePlaces': 50,
            'transmission': 'Automatique',
            'disponible': true,
            'description':
                'Bus moderne et confortable pour le transport de groupes, équipé de la climatisation.',
          },
          {
            'nom': 'Tesla Model 3',
            'type': 'voiture',
            'prixParJour': 600.0,
            'nombrePlaces': 5,
            'transmission': 'Automatique',
            'disponible': false,
            'description':
                'Voiture électrique haut de gamme avec autopilot et performances exceptionnelles.',
          },
          {
            'nom': 'BMW X5',
            'type': 'voiture',
            'prixParJour': 700.0,
            'nombrePlaces': 7,
            'transmission': 'Automatique',
            'disponible': true,
            'description':
                'SUV de luxe spacieux avec intérieur premium et technologies avancées.',
          },
        ];

        for (var vehicle in vehicles) {
          await _firestore.collection(_vehiclesCollection).add(vehicle);
        }

        print('Données initiales insérées avec succès');
      }
    } catch (e) {
      print('Erreur lors de l\'insertion des données initiales: $e');
    }
  }

  // ==================== GESTION DES UTILISATEURS ====================

  // Créer un nouvel utilisateur
  Future<User?> registerUser(
    String email,
    String password,
    String nom,
    String prenom,
  ) async {
    try {
      // Créer l'utilisateur dans Firebase Authentication
      final userCredential = await _auth.createUserWithEmailAndPassword(
        email: email,
        password: password,
      );

      // Ajouter les informations supplémentaires dans Firestore
      await _firestore
          .collection(_usersCollection)
          .doc(userCredential.user!.uid)
          .set({'email': email, 'nom': nom, 'prenom': prenom});

      // Récupérer l'utilisateur complet
      final user = User(
        id: userCredential.user!.uid,
        email: email,
        password: '', // Ne pas stocker le mot de passe
        nom: nom,
        prenom: prenom,
      );

      currentUser = user;
      print('Utilisateur créé: ${user.email}');
      return user;
    } catch (e) {
      print('Erreur lors de la création de l\'utilisateur: $e');
      return null;
    }
  }

  // Se connecter
  Future<User?> loginUser(String email, String password) async {
    try {
      // Authentifier avec Firebase Authentication
      final userCredential = await _auth.signInWithEmailAndPassword(
        email: email,
        password: password,
      );

      // Récupérer les informations depuis Firestore
      final doc = await _firestore
          .collection(_usersCollection)
          .doc(userCredential.user!.uid)
          .get();

      if (doc.exists) {
        final data = doc.data()!;
        final user = User(
          id: doc.id,
          email: data['email'],
          password: '',
          nom: data['nom'],
          prenom: data['prenom'],
        );

        currentUser = user;
        print('Connexion réussie: ${user.email}');
        return user;
      }
      return null;
    } catch (e) {
      print('Erreur de connexion: $e');
      return null;
    }
  }

  // Se déconnecter
  Future<void> logoutUser() async {
    await _auth.signOut();
    currentUser = null;
    print('Déconnexion réussie');
  }

  // Récupérer tous les utilisateurs
  Future<List<User>> getAllUsers() async {
    try {
      final snapshot = await _firestore.collection(_usersCollection).get();
      return snapshot.docs.map((doc) {
        final data = doc.data();
        return User(
          id: doc.id,
          email: data['email'],
          password: '',
          nom: data['nom'],
          prenom: data['prenom'],
        );
      }).toList();
    } catch (e) {
      print('Erreur lors de la récupération des utilisateurs: $e');
      return [];
    }
  }

  // ==================== GESTION DES VÉHICULES ====================

  // Récupérer tous les véhicules
  Future<List<Vehicle>> getAllVehicles() async {
    try {
      final snapshot = await _firestore.collection(_vehiclesCollection).get();
      return snapshot.docs.map((doc) {
        final data = doc.data();
        return Vehicle(
          id: doc.id,
          nom: data['nom'],
          type: data['type'],
          prixParJour: (data['prixParJour'] as num).toDouble(),
          nombrePlaces: data['nombrePlaces'],
          transmission: data['transmission'],
          disponible: data['disponible'],
          description: data['description'] ?? '',
        );
      }).toList();
    } catch (e) {
      print('Erreur lors de la récupération des véhicules: $e');
      return [];
    }
  }

  // Récupérer un véhicule par ID
  Future<Vehicle?> getVehicleById(String id) async {
    try {
      final doc = await _firestore
          .collection(_vehiclesCollection)
          .doc(id)
          .get();
      if (doc.exists) {
        final data = doc.data()!;
        return Vehicle(
          id: doc.id,
          nom: data['nom'],
          type: data['type'],
          prixParJour: (data['prixParJour'] as num).toDouble(),
          nombrePlaces: data['nombrePlaces'],
          transmission: data['transmission'],
          disponible: data['disponible'],
          description: data['description'] ?? '',
        );
      }
      return null;
    } catch (e) {
      print('Erreur lors de la récupération du véhicule: $e');
      return null;
    }
  }

  // Ajouter un véhicule
  Future<void> addVehicle(Vehicle vehicle) async {
    try {
      await _firestore.collection(_vehiclesCollection).add({
        'nom': vehicle.nom,
        'type': vehicle.type,
        'prixParJour': vehicle.prixParJour,
        'nombrePlaces': vehicle.nombrePlaces,
        'transmission': vehicle.transmission,
        'disponible': vehicle.disponible,
        'description': vehicle.description,
      });
      print('Véhicule ajouté: ${vehicle.nom}');
    } catch (e) {
      print('Erreur lors de l\'ajout du véhicule: $e');
    }
  }

  // Mettre à jour un véhicule
  Future<void> updateVehicle(Vehicle vehicle) async {
    try {
      await _firestore.collection(_vehiclesCollection).doc(vehicle.id).update({
        'nom': vehicle.nom,
        'type': vehicle.type,
        'prixParJour': vehicle.prixParJour,
        'nombrePlaces': vehicle.nombrePlaces,
        'transmission': vehicle.transmission,
        'disponible': vehicle.disponible,
        'description': vehicle.description,
      });
      print('Véhicule mis à jour: ${vehicle.nom}');
    } catch (e) {
      print('Erreur lors de la mise à jour du véhicule: $e');
    }
  }

  // ==================== GESTION DES LOCATIONS ====================

  // Créer une location
  Future<void> createLocation(Location location) async {
    try {
      await _firestore.collection(_locationsCollection).add({
        'userId': location.userId,
        'vehicleId': location.vehicleId,
        'dateDebut': Timestamp.fromDate(location.dateDebut),
        'dateFin': Timestamp.fromDate(location.dateFin),
        'prixTotal': location.prixTotal,
        'statut': location.statut,
      });

      // Mettre à jour la disponibilité du véhicule
      await _firestore
          .collection(_vehiclesCollection)
          .doc(location.vehicleId)
          .update({'disponible': false});

      print('Location créée avec succès');
    } catch (e) {
      print('Erreur lors de la création de la location: $e');
    }
  }

  // Récupérer les locations d'un utilisateur
  Future<List<Location>> getLocationsByUserId(String userId) async {
    try {
      final snapshot = await _firestore
          .collection(_locationsCollection)
          .where('userId', isEqualTo: userId)
          .orderBy('dateDebut', descending: true)
          .get();

      return snapshot.docs.map((doc) {
        final data = doc.data();
        return Location(
          id: doc.id,
          userId: data['userId'],
          vehicleId: data['vehicleId'],
          dateDebut: (data['dateDebut'] as Timestamp).toDate(),
          dateFin: (data['dateFin'] as Timestamp).toDate(),
          prixTotal: (data['prixTotal'] as num).toDouble(),
          statut: data['statut'],
        );
      }).toList();
    } catch (e) {
      print('Erreur lors de la récupération des locations: $e');
      return [];
    }
  }

  // Annuler une location
  Future<void> cancelLocation(String locationId, String vehicleId) async {
    try {
      // Mettre à jour le statut de la location
      await _firestore.collection(_locationsCollection).doc(locationId).update({
        'statut': 'annulée',
      });

      // Rendre le véhicule disponible
      await _firestore.collection(_vehiclesCollection).doc(vehicleId).update({
        'disponible': true,
      });

      print('Location annulée avec succès');
    } catch (e) {
      print('Erreur lors de l\'annulation de la location: $e');
    }
  }

  // Récupérer toutes les locations
  Future<List<Location>> getAllLocations() async {
    try {
      final snapshot = await _firestore
          .collection(_locationsCollection)
          .orderBy('dateDebut', descending: true)
          .get();

      return snapshot.docs.map((doc) {
        final data = doc.data();
        return Location(
          id: doc.id,
          userId: data['userId'],
          vehicleId: data['vehicleId'],
          dateDebut: (data['dateDebut'] as Timestamp).toDate(),
          dateFin: (data['dateFin'] as Timestamp).toDate(),
          prixTotal: (data['prixTotal'] as num).toDouble(),
          statut: data['statut'],
        );
      }).toList();
    } catch (e) {
      print('Erreur lors de la récupération des locations: $e');
      return [];
    }
  }
}
