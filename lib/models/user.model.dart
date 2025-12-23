class User {
  final String? id;
  final String email;
  final String password;
  final String nom;
  final String prenom;
  final String? telephone;
  final DateTime dateInscription;
  final bool isAdmin; // Nouveau champ pour identifier les admins

  // Informations du permis de conduire
  final String? numeroPermis;
  final DateTime? dateExpirationPermis;
  final String? dateNaissance;

  User({
    this.id,
    required this.email,
    required this.password,
    required this.nom,
    required this.prenom,
    this.telephone,
    DateTime? dateInscription,
    this.isAdmin = false,
    this.numeroPermis,
    this.dateExpirationPermis,
    this.dateNaissance,
  }) : dateInscription = dateInscription ?? DateTime.now();

  // Convertir en Map pour la base de données
  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'email': email,
      'password': password,
      'nom': nom,
      'prenom': prenom,
      'telephone': telephone,
      'dateInscription': dateInscription.toIso8601String(),
      'isAdmin': isAdmin,
      'numeroPermis': numeroPermis,
      'dateExpirationPermis': dateExpirationPermis?.toIso8601String(),
      'dateNaissance': dateNaissance,
    };
  }

  // Créer un User depuis un Map
  factory User.fromMap(Map<String, dynamic> map) {
    return User(
      id: map['id'],
      email: map['email'],
      password: map['password'],
      nom: map['nom'],
      prenom: map['prenom'],
      telephone: map['telephone'],
      dateInscription: DateTime.parse(map['dateInscription']),
      isAdmin: map['isAdmin'] ?? false,
      numeroPermis: map['numeroPermis'],
      dateExpirationPermis: map['dateExpirationPermis'] != null
          ? DateTime.parse(map['dateExpirationPermis'])
          : null,
      dateNaissance: map['dateNaissance'],
    );
  }

  @override
  String toString() {
    return 'User{id: $id, email: $email, nom: $nom, prenom: $prenom, isAdmin: $isAdmin}';
  }
}
