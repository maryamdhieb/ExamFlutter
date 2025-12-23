class Vehicle {
  final String? id;
  final String nom;
  final String type; // Voiture, Moto, Utilitaire, Bus, Électrique
  final double prixParJour;
  final int nombrePlaces;
  final String transmission; // Automatique, Manuelle
  final bool disponible;
  final String? description;
  final String? marque;
  final String? modele;
  final int? annee;

  Vehicle({
    this.id,
    required this.nom,
    required this.type,
    required this.prixParJour,
    required this.nombrePlaces,
    required this.transmission,
    this.disponible = true,
    this.description,
    this.marque,
    this.modele,
    this.annee,
  });

  // Convertir en Map pour la base de données
  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'nom': nom,
      'type': type,
      'prixParJour': prixParJour,
      'nombrePlaces': nombrePlaces,
      'transmission': transmission,
      'disponible': disponible ? 1 : 0,
      'description': description,
      'marque': marque,
      'modele': modele,
      'annee': annee,
    };
  }

  // Créer un Vehicle depuis un Map
  factory Vehicle.fromMap(Map<String, dynamic> map) {
    return Vehicle(
      id: map['id'],
      nom: map['nom'],
      type: map['type'],
      prixParJour: map['prixParJour'],
      nombrePlaces: map['nombrePlaces'],
      transmission: map['transmission'],
      disponible: map['disponible'] == 1,
      description: map['description'],
      marque: map['marque'],
      modele: map['modele'],
      annee: map['annee'],
    );
  }

  @override
  String toString() {
    return 'Vehicle{id: $id, nom: $nom, type: $type, prix: $prixParJour DH/jour}';
  }
}
