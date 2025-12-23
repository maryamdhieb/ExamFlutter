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

    // Vérifier si un utilisateur est déjà connecté
    final currentAuthUser = _auth.currentUser;
    if (currentAuthUser != null) {
      print(
        'Utilisateur Firebase Auth détecté au démarrage: ${currentAuthUser.email}',
      );
    } else {
      print('Aucun utilisateur Firebase Auth au démarrage');
    }

    await _insertInitialData();

    // Créer l'utilisateur admin s'il n'existe pas
    await createAdminUser();

    // Créer l'utilisateur Hiba s'il n'existe pas
    await createHibaUser();

    // Nettoyer les réservations annulées au démarrage
    await deleteAllCancelledLocations();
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
          telephone: data['telephone'],
          isAdmin: data['isAdmin'] ?? false,
          numeroPermis: data['numeroPermis'],
          dateExpirationPermis: data['dateExpirationPermis'] != null
              ? DateTime.parse(data['dateExpirationPermis'])
              : null,
          dateNaissance: data['dateNaissance'],
        );

        currentUser = user;
        print('Connexion réussie: ${user.email} (Admin: ${user.isAdmin})');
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

  // Récupérer un utilisateur par son ID
  Future<User?> getUserById(String userId) async {
    try {
      final doc = await _firestore
          .collection(_usersCollection)
          .doc(userId)
          .get();

      if (doc.exists) {
        final data = doc.data()!;
        final user = User(
          id: doc.id,
          email: data['email'],
          password: '',
          nom: data['nom'],
          prenom: data['prenom'],
          telephone: data['telephone'],
          isAdmin: data['isAdmin'] ?? false,
          numeroPermis: data['numeroPermis'],
          dateExpirationPermis: data['dateExpirationPermis'] != null
              ? DateTime.parse(data['dateExpirationPermis'])
              : null,
          dateNaissance: data['dateNaissance'],
        );

        currentUser = user;
        return user;
      }
      return null;
    } catch (e) {
      print('Erreur lors de la récupération de l\'utilisateur: $e');
      return null;
    }
  }

  // Ajouter un nouvel utilisateur
  Future<void> addUser(User user) async {
    try {
      await _firestore
          .collection(_usersCollection)
          .doc(user.id)
          .set(user.toMap());
      print('✅ Utilisateur ajouté: ${user.email}');
    } catch (e) {
      print('❌ Erreur lors de l\'ajout de l\'utilisateur: $e');
      rethrow;
    }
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
          telephone: data['telephone'],
          isAdmin: data['isAdmin'] ?? false,
          numeroPermis: data['numeroPermis'],
          dateExpirationPermis: data['dateExpirationPermis'] != null
              ? DateTime.parse(data['dateExpirationPermis'])
              : null,
          dateNaissance: data['dateNaissance'],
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
      print('🚗 Total véhicules trouvés: ${snapshot.docs.length}');
      final vehicles = snapshot.docs.map((doc) {
        final data = doc.data();
        print('  - ID: ${doc.id}, Nom: ${data['nom']}');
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
      return vehicles;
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
      print('Création de la location...');
      print('UserId: ${location.userId}');
      print('VehicleId: ${location.vehicleId}');
      print('DateDebut: ${location.dateDebut}');
      print('DateFin: ${location.dateFin}');
      print('PrixTotal: ${location.prixTotal}');

      final docRef = await _firestore.collection(_locationsCollection).add({
        'userId': location.userId,
        'vehicleId': location.vehicleId,
        'dateDebut': Timestamp.fromDate(location.dateDebut),
        'dateFin': Timestamp.fromDate(location.dateFin),
        'prixTotal': location.prixTotal,
        'statut': location.statut,
      });

      print('Location créée avec ID: ${docRef.id}');

      // Mettre à jour la disponibilité du véhicule
      await _firestore
          .collection(_vehiclesCollection)
          .doc(location.vehicleId)
          .update({'disponible': false});

      print('Location créée avec succès');
    } catch (e, stackTrace) {
      print('Erreur lors de la création de la location: $e');
      print('Stack trace: $stackTrace');
      rethrow; // Relancer l'erreur pour la gérer dans le code appelant
    }
  }

  // Récupérer les locations d'un utilisateur
  Future<List<Location>> getLocationsByUserId(String userId) async {
    try {
      print('Récupération des locations pour userId: $userId');

      final snapshot = await _firestore
          .collection(_locationsCollection)
          .where('userId', isEqualTo: userId)
          .get();

      print('Nombre de locations trouvées: ${snapshot.docs.length}');

      final locations = <Location>[];

      for (var doc in snapshot.docs) {
        final data = doc.data();
        print('Location doc: ${doc.id}, data: $data');

        // Récupérer les informations du véhicule
        String? vehicleNom;
        try {
          final vehicleDoc = await _firestore
              .collection(_vehiclesCollection)
              .doc(data['vehicleId'])
              .get();
          if (vehicleDoc.exists) {
            vehicleNom = vehicleDoc.data()?['nom'];
            print(
              'Véhicule trouvé: $vehicleNom pour vehicleId: ${data['vehicleId']}',
            );
          } else {
            print('Aucun véhicule trouvé pour vehicleId: ${data['vehicleId']}');
          }
        } catch (e) {
          print('Erreur lors de la récupération du véhicule: $e');
        }

        print('Création Location avec vehicleNom: $vehicleNom');

        locations.add(
          Location(
            id: doc.id,
            userId: data['userId'],
            vehicleId: data['vehicleId'],
            dateDebut: (data['dateDebut'] as Timestamp).toDate(),
            dateFin: (data['dateFin'] as Timestamp).toDate(),
            prixTotal: (data['prixTotal'] as num).toDouble(),
            statut: data['statut'],
            vehicleNom: vehicleNom,
          ),
        );
      }

      // Trier par date de début (le plus récent en premier)
      locations.sort((a, b) => b.dateDebut.compareTo(a.dateDebut));

      print('Locations enrichies: ${locations.length}');
      return locations;
    } catch (e, stackTrace) {
      print('Erreur lors de la récupération des locations: $e');
      print('Stack trace: $stackTrace');
      return [];
    }
  } // Annuler une location

  // Annuler et supprimer une location
  Future<void> cancelLocation(String locationId, String vehicleId) async {
    try {
      print('Suppression de la location: $locationId');

      // Supprimer la location
      await _firestore
          .collection(_locationsCollection)
          .doc(locationId)
          .delete();

      print('Location supprimée, mise à jour du véhicule: $vehicleId');

      // Rendre le véhicule disponible
      await _firestore.collection(_vehiclesCollection).doc(vehicleId).update({
        'disponible': true,
      });

      print('Location supprimée avec succès');
    } catch (e, stackTrace) {
      print('Erreur lors de la suppression de la location: $e');
      print('Stack trace: $stackTrace');
      rethrow;
    }
  }

  // Supprimer toutes les réservations annulées
  Future<void> deleteAllCancelledLocations() async {
    try {
      print('Suppression de toutes les réservations annulées...');

      final snapshot = await _firestore
          .collection(_locationsCollection)
          .where('statut', isEqualTo: 'annulée')
          .get();

      print('Réservations annulées trouvées: ${snapshot.docs.length}');

      for (var doc in snapshot.docs) {
        final data = doc.data();

        // Supprimer la réservation
        await _firestore.collection(_locationsCollection).doc(doc.id).delete();

        // Rendre le véhicule disponible
        if (data['vehicleId'] != null) {
          await _firestore
              .collection(_vehiclesCollection)
              .doc(data['vehicleId'])
              .update({'disponible': true});
        }

        print('Réservation ${doc.id} supprimée');
      }

      print('Toutes les réservations annulées ont été supprimées');
    } catch (e) {
      print('Erreur lors de la suppression des réservations annulées: $e');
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

  // Stream de toutes les locations (pour l'admin)
  Stream<List<Location>> getAllLocationsStream() {
    return _firestore
        .collection(_locationsCollection)
        .orderBy('dateDebut', descending: true)
        .snapshots()
        .map((snapshot) {
          return snapshot.docs.map((doc) {
            final data = doc.data();
            return Location(
              id: doc.id,
              userId: data['userId'],
              vehicleId: data['vehicleId'],
              dateDebut: (data['dateDebut'] as Timestamp).toDate(),
              dateFin: (data['dateFin'] as Timestamp).toDate(),
              prixTotal: (data['prixTotal'] as num).toDouble(),
              statut: data['statut'] ?? 'En attente',
            );
          }).toList();
        });
  }

  // Stream des véhicules (pour l'admin)
  Stream<List<Vehicle>> getVehiclesStream() {
    return _firestore.collection(_vehiclesCollection).snapshots().map((
      snapshot,
    ) {
      return snapshot.docs.map((doc) {
        final data = doc.data();
        return Vehicle(
          id: doc.id,
          nom: data['nom'],
          type: data['type'],
          prixParJour: (data['prixParJour'] as num).toDouble(),
          nombrePlaces: data['nombrePlaces'] ?? 5,
          transmission: data['transmission'] ?? 'Manuelle',
          disponible: data['disponible'] ?? true,
          description: data['description'],
          marque: data['marque'],
          modele: data['modele'],
          annee: data['annee'],
        );
      }).toList();
    });
  }

  // Supprimer un véhicule
  Future<void> deleteVehicle(String vehicleId) async {
    try {
      await _firestore.collection(_vehiclesCollection).doc(vehicleId).delete();
      print('Véhicule supprimé: $vehicleId');
    } catch (e) {
      print('Erreur lors de la suppression du véhicule: $e');
      rethrow;
    }
  }

  // Créer un véhicule
  Future<void> createVehicle(Vehicle vehicle) async {
    try {
      await _firestore.collection(_vehiclesCollection).add({
        'nom': vehicle.nom,
        'type': vehicle.type,
        'prixParJour': vehicle.prixParJour,
        'nombrePlaces': vehicle.nombrePlaces,
        'transmission': vehicle.transmission,
        'disponible': vehicle.disponible,
        'description': vehicle.description,
        'marque': vehicle.marque,
        'modele': vehicle.modele,
        'annee': vehicle.annee,
      });
      print('Véhicule créé: ${vehicle.nom}');
    } catch (e) {
      print('Erreur lors de la création du véhicule: $e');
      rethrow;
    }
  }

  // Mettre à jour une location (pour changer le statut)
  Future<void> updateLocation(Location location) async {
    try {
      await _firestore
          .collection(_locationsCollection)
          .doc(location.id)
          .update({
            'statut': location.statut,
            'userId': location.userId,
            'vehicleId': location.vehicleId,
            'dateDebut': Timestamp.fromDate(location.dateDebut),
            'dateFin': Timestamp.fromDate(location.dateFin),
            'prixTotal': location.prixTotal,
          });
      print('Location mise à jour: ${location.id}');
    } catch (e) {
      print('Erreur lors de la mise à jour de la location: $e');
      rethrow;
    }
  }

  // Créer un utilisateur admin
  Future<void> createAdminUser() async {
    try {
      const email = 'admin@example.com';
      const password = 'admin123';

      // Créer l'utilisateur dans Firebase Auth
      auth.UserCredential userCredential;
      try {
        userCredential = await _auth.createUserWithEmailAndPassword(
          email: email,
          password: password,
        );
        print('Nouveau compte admin créé dans Firebase Auth');
      } catch (e) {
        // Si l'utilisateur existe déjà, on le récupère
        print('Utilisateur admin existe déjà dans Auth, connexion...');
        userCredential = await _auth.signInWithEmailAndPassword(
          email: email,
          password: password,
        );
      }

      // FORCER la mise à jour dans Firestore avec isAdmin: true
      await _firestore
          .collection(_usersCollection)
          .doc(userCredential.user!.uid)
          .set(
            {
              'email': email,
              'password': password,
              'nom': 'Admin',
              'prenom': 'Système',
              'telephone': '+216 99 999 999',
              'dateInscription': DateTime.now().toIso8601String(),
              'isAdmin': true,
            },
            SetOptions(merge: true),
          ); // merge: true pour ne pas écraser les autres champs

      print('✅ Utilisateur admin créé/mis à jour avec succès !');
      print('📧 Email: $email');
      print('🔑 Mot de passe: $password');
      print('👑 isAdmin: true');
    } catch (e) {
      print('❌ Erreur lors de la création de l\'admin: $e');
      rethrow;
    }
  }

  // Créer automatiquement l'utilisateur Hiba au démarrage
  Future<void> createHibaUser() async {
    try {
      const email = 'hibabouchaala2002@gmail.com';
      const password = 'hiba123';

      // Créer l'utilisateur dans Firebase Auth
      auth.UserCredential userCredential;
      try {
        userCredential = await _auth.createUserWithEmailAndPassword(
          email: email,
          password: password,
        );
        print('Nouveau compte Hiba créé dans Firebase Auth');
      } catch (e) {
        // Si l'utilisateur existe déjà, on le récupère
        print('Utilisateur Hiba existe déjà dans Auth, connexion...');
        userCredential = await _auth.signInWithEmailAndPassword(
          email: email,
          password: password,
        );
      }

      // Créer/Mettre à jour dans Firestore
      await _firestore
          .collection(_usersCollection)
          .doc(userCredential.user!.uid)
          .set({
            'email': email,
            'password': password,
            'nom': 'Bouchaala',
            'prenom': 'Hiba',
            'telephone': '+216 20 000 000',
            'dateInscription': DateTime.now().toIso8601String(),
            'isAdmin': false,
          }, SetOptions(merge: true));

      print('✅ Utilisateur Hiba créé/mis à jour avec succès !');
      print('📧 Email: $email');
      print('🔑 Mot de passe: $password');
      print('👤 Utilisateur: Hiba Bouchaala');
    } catch (e) {
      print('❌ Erreur lors de la création de Hiba: $e');
      rethrow;
    }
  }
}
