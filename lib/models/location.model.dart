class Location {
  final String? id;
  final String userId;
  final String vehicleId;
  final DateTime dateDebut;
  final DateTime dateFin;
  final double prixTotal;
  final String statut; // En cours, Terminée, Annulée
  final DateTime dateReservation;

  // Informations supplémentaires (non stockées dans la BD, mais utiles pour l'affichage)
  String? userNom;
  String? userPrenom;
  String? vehicleNom;

  Location({
    this.id,
    required this.userId,
    required this.vehicleId,
    required this.dateDebut,
    required this.dateFin,
    required this.prixTotal,
    this.statut = 'En attente',
    DateTime? dateReservation,
    this.userNom,
    this.userPrenom,
    this.vehicleNom,
  }) : dateReservation = dateReservation ?? DateTime.now();

  // Calculer le nombre de jours de location
  int get nombreJours {
    return dateFin.difference(dateDebut).inDays + 1;
  }

  // Convertir en Map pour la base de données
  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'userId': userId,
      'vehicleId': vehicleId,
      'dateDebut': dateDebut.toIso8601String(),
      'dateFin': dateFin.toIso8601String(),
      'prixTotal': prixTotal,
      'statut': statut,
      'dateReservation': dateReservation.toIso8601String(),
    };
  }

  // Créer une Location depuis un Map
  factory Location.fromMap(Map<String, dynamic> map) {
    return Location(
      id: map['id'],
      userId: map['userId'],
      vehicleId: map['vehicleId'],
      dateDebut: DateTime.parse(map['dateDebut']),
      dateFin: DateTime.parse(map['dateFin']),
      prixTotal: map['prixTotal'],
      statut: map['statut'],
      dateReservation: DateTime.parse(map['dateReservation']),
      userNom: map['userNom'],
      userPrenom: map['userPrenom'],
      vehicleNom: map['vehicleNom'],
    );
  }

  @override
  String toString() {
    return 'Location{id: $id, vehicleId: $vehicleId, dateDebut: $dateDebut, dateFin: $dateFin, statut: $statut}';
  }
}
