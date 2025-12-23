import 'dart:typed_data';
import 'dart:io';
import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';
import 'package:google_mlkit_face_detection/google_mlkit_face_detection.dart';
import 'package:image/image.dart' as img;

class ScannedDocumentData {
  String? nom;
  String? prenom;
  String? numeroDocument;
  DateTime? dateExpiration;
  String? dateNaissance;
  String? rawText;
  Uint8List? photoVisage; // Photo du visage extraite du permis
  Uint8List? photoPermisComplete; // Photo complète du permis

  ScannedDocumentData({
    this.nom,
    this.prenom,
    this.numeroDocument,
    this.dateExpiration,
    this.dateNaissance,
    this.rawText,
    this.photoVisage,
    this.photoPermisComplete,
  });

  @override
  String toString() {
    return '''
Nom: ${nom ?? 'Non détecté'}
Prénom: ${prenom ?? 'Non détecté'}
Numéro: ${numeroDocument ?? 'Non détecté'}
Date d'expiration: ${dateExpiration != null ? dateExpiration.toString().substring(0, 10) : 'Non détecté'}
Date de naissance: ${dateNaissance ?? 'Non détecté'}
Photo visage: ${photoVisage != null ? 'Détectée' : 'Non détectée'}
''';
  }
}

class DocumentScannerService {
  final textRecognizer = TextRecognizer(script: TextRecognitionScript.latin);
  final faceDetector = FaceDetector(
    options: FaceDetectorOptions(
      enableLandmarks: true,
      enableClassification: true,
      enableTracking: false,
      performanceMode: FaceDetectorMode.accurate,
    ),
  );

  /// Scanner un document (permis de conduire ou carte d'identité)
  Future<ScannedDocumentData> scanDocument(String imagePath) async {
    try {
      final inputImage = InputImage.fromFilePath(imagePath);

      // 1. Reconnaissance du texte
      final recognizedText = await textRecognizer.processImage(inputImage);
      print('📄 Texte reconnu:\n${recognizedText.text}');

      // 2. Détection des visages
      final faces = await faceDetector.processImage(inputImage);
      print('👤 Nombre de visages détectés: ${faces.length}');

      // 3. Extraire les informations du document
      final data = _extractDocumentInfo(recognizedText.text);
      data.rawText = recognizedText.text;

      // 4. Sauvegarder l'image complète du permis
      final imageFile = File(imagePath);
      data.photoPermisComplete = await imageFile.readAsBytes();
      print('📸 Photo complète du permis sauvegardée');

      // 5. Extraire la photo du visage
      if (faces.isNotEmpty) {
        data.photoVisage = await _extractFaceImage(imagePath, faces.first);
        print('✅ Photo du visage extraite avec succès');
      } else {
        print('⚠️ Aucun visage détecté dans le permis');
      }

      return data;
    } catch (e) {
      print('❌ Erreur lors du scan: $e');
      return ScannedDocumentData(rawText: 'Erreur: $e');
    }
  }

  /// Extraire la photo du visage depuis l'image du permis
  Future<Uint8List?> _extractFaceImage(String imagePath, Face face) async {
    try {
      // Lire l'image complète
      final imageFile = File(imagePath);
      final imageBytes = await imageFile.readAsBytes();
      final image = img.decodeImage(imageBytes);

      if (image == null) {
        print('❌ Impossible de decoder image');
        return null;
      }

      // Obtenir les coordonnées du visage
      final boundingBox = face.boundingBox;

      // Ajouter une marge autour du visage (20% de chaque côté)
      final margin = (boundingBox.width * 0.2).toInt();

      int left = (boundingBox.left - margin).clamp(0, image.width).toInt();
      int top = (boundingBox.top - margin).clamp(0, image.height).toInt();
      int width = (boundingBox.width + margin * 2)
          .clamp(0, image.width - left)
          .toInt();
      int height = (boundingBox.height + margin * 2)
          .clamp(0, image.height - top)
          .toInt();

      print(
        '📐 Coordonnées du visage: left=$left, top=$top, width=$width, height=$height',
      );

      // Recadrer l'image pour extraire le visage
      final faceImage = img.copyCrop(
        image,
        x: left,
        y: top,
        width: width,
        height: height,
      );

      // Convertir en bytes (PNG pour meilleure qualité)
      final faceBytes = img.encodePng(faceImage);

      print('✅ Visage extrait: ${faceBytes.length} bytes');
      return Uint8List.fromList(faceBytes);
    } catch (e) {
      print('❌ Erreur lors de extraction du visage: $e');
      return null;
    }
  }

  /// Extraire les informations d'un permis de conduire tunisien
  ScannedDocumentData _extractDocumentInfo(String text) {
    final data = ScannedDocumentData();
    final lines = text.split('\n').map((l) => l.trim()).toList();

    print('📋 Analyse de ${lines.length} lignes');
    print('📄 Texte complet:\n$text');

    // Chercher les patterns spécifiques du permis tunisien
    for (int i = 0; i < lines.length; i++) {
      final line = lines[i];
      final lineUpper = line.toUpperCase();

      print('Ligne $i: "$line"');

      // Pattern pour "1. NOM" ou juste le chiffre 1 suivi du nom
      if (RegExp(r'^1[\.\s]').hasMatch(line) && i + 1 < lines.length) {
        // Le nom est sur la ligne suivante ou sur la même ligne
        final nomMatch = RegExp(r'^1[\.\s]+(.+)$').firstMatch(line);
        if (nomMatch != null && nomMatch.group(1)!.isNotEmpty) {
          data.nom = _cleanText(nomMatch.group(1)!);
        } else if (i + 1 < lines.length) {
          data.nom = _cleanText(lines[i + 1]);
        }
        print('✅ Nom trouvé: ${data.nom}');
      }

      // Pattern pour "2. PRENOM"
      if (RegExp(r'^2[\.\s]').hasMatch(line)) {
        final prenomMatch = RegExp(r'^2[\.\s]+(.+)$').firstMatch(line);
        if (prenomMatch != null && prenomMatch.group(1)!.isNotEmpty) {
          data.prenom = _cleanText(prenomMatch.group(1)!);
        } else if (i + 1 < lines.length) {
          data.prenom = _cleanText(lines[i + 1]);
        }
        print('✅ Prénom trouvé: ${data.prenom}');
      }

      // Pattern pour "4a" suivi de la date de naissance (avec ou sans point, avec espaces)
      if (RegExp(r'4\s*a[\.\s:]', caseSensitive: false).hasMatch(line)) {
        // Chercher date sur la même ligne
        final dateMatch = RegExp(
          r'(\d{2})[-/\.\s]+(\d{2})[-/\.\s]+(\d{4})',
        ).firstMatch(line);
        if (dateMatch != null) {
          data.dateNaissance =
              '${dateMatch.group(1)}/${dateMatch.group(2)}/${dateMatch.group(3)}';
          print(
            '✅ Date de naissance trouvée (4a même ligne): ${data.dateNaissance}',
          );
        } else if (i + 1 < lines.length) {
          // Chercher sur la ligne suivante
          final nextDateMatch = RegExp(
            r'(\d{2})[-/\.\s]+(\d{2})[-/\.\s]+(\d{4})',
          ).firstMatch(lines[i + 1]);
          if (nextDateMatch != null) {
            data.dateNaissance =
                '${nextDateMatch.group(1)}/${nextDateMatch.group(2)}/${nextDateMatch.group(3)}';
            print(
              '✅ Date de naissance trouvée (ligne après 4a): ${data.dateNaissance}',
            );
          }
        }
      }

      // Pattern pour "4c" suivi de la date d'expiration (avec ou sans point, avec espaces)
      if (RegExp(r'4\s*c[\.\s:]', caseSensitive: false).hasMatch(line)) {
        final dateMatch = RegExp(
          r'(\d{2})[-/\.\s]+(\d{2})[-/\.\s]+(\d{4})',
        ).firstMatch(line);
        if (dateMatch != null) {
          final dateStr =
              '${dateMatch.group(1)}/${dateMatch.group(2)}/${dateMatch.group(3)}';
          data.dateExpiration = _parseDate(dateStr);
          print('✅ Date d\'expiration trouvée (4c même ligne): $dateStr');
        } else if (i + 1 < lines.length) {
          final nextDateMatch = RegExp(
            r'(\d{2})[-/\.\s]+(\d{2})[-/\.\s]+(\d{4})',
          ).firstMatch(lines[i + 1]);
          if (nextDateMatch != null) {
            final dateStr =
                '${nextDateMatch.group(1)}/${nextDateMatch.group(2)}/${nextDateMatch.group(3)}';
            data.dateExpiration = _parseDate(dateStr);
            print('✅ Date d\'expiration trouvée (ligne après 4c): $dateStr');
          }
        }
      }

      // Pattern pour "4d" suivi du numéro (avec ou sans point, avec espaces)
      if (RegExp(r'4\s*d[\.\s:]', caseSensitive: false).hasMatch(line)) {
        final numeroMatch = RegExp(r'(\d{7,9})').firstMatch(line);
        if (numeroMatch != null) {
          data.numeroDocument = numeroMatch.group(1);
          print('✅ Numéro document (4d) trouvé: ${data.numeroDocument}');
        } else if (i + 1 < lines.length) {
          final nextNumeroMatch = RegExp(r'(\d{7,9})').firstMatch(lines[i + 1]);
          if (nextNumeroMatch != null) {
            data.numeroDocument = nextNumeroMatch.group(1);
            print(
              '✅ Numéro document (4d ligne suivante): ${data.numeroDocument}',
            );
          }
        }
      }

      // Pattern pour "5" suivi du deuxième numéro (format XX/XXXXXX)
      if (RegExp(r'^5[\.\s]').hasMatch(line)) {
        final numeroMatch = RegExp(
          r'(\d{2})\s*[/]\s*(\d{5,7})',
        ).firstMatch(line);
        if (numeroMatch != null) {
          final numero5 = '${numeroMatch.group(1)}/${numeroMatch.group(2)}';
          // Combiner avec le numéro 4d
          if (data.numeroDocument != null &&
              !data.numeroDocument!.contains('/')) {
            data.numeroDocument = '${data.numeroDocument} - $numero5';
          } else if (data.numeroDocument == null) {
            data.numeroDocument = numero5;
          }
          print('✅ Numéro document (5) trouvé: $numero5');
        } else if (i + 1 < lines.length) {
          final nextNumeroMatch = RegExp(
            r'(\d{2})\s*[/]\s*(\d{5,7})',
          ).firstMatch(lines[i + 1]);
          if (nextNumeroMatch != null) {
            final numero5 =
                '${nextNumeroMatch.group(1)}/${nextNumeroMatch.group(2)}';
            if (data.numeroDocument != null &&
                !data.numeroDocument!.contains('/')) {
              data.numeroDocument = '${data.numeroDocument} - $numero5';
            } else if (data.numeroDocument == null) {
              data.numeroDocument = numero5;
            }
            print('✅ Numéro document (5 ligne suivante) trouvé: $numero5');
          }
        }
      }

      // Si on trouve "PERMIS DE CONDUIRE", c'est un permis tunisien
      if (lineUpper.contains('PERMIS') && lineUpper.contains('CONDUIRE')) {
        print('✅ Permis de conduire tunisien détecté');
      }
    }

    // Recherche alternative si les données ne sont pas encore trouvées

    // Si date de naissance pas trouvée, chercher toutes les dates
    if (data.dateNaissance == null) {
      print('🔍 Recherche alternative pour date de naissance...');
      final allDateMatches = RegExp(
        r'(\d{2})[-/\.\s]+(\d{2})[-/\.\s]+(\d{4})',
      ).allMatches(text);
      for (final match in allDateMatches) {
        final dateStr = '${match.group(1)}/${match.group(2)}/${match.group(3)}';
        final date = _parseDate(dateStr);
        // La date de naissance doit être dans le passé, entre 1950 et 2010
        if (date != null &&
            date.isBefore(DateTime.now()) &&
            date.year >= 1950 &&
            date.year <= 2010) {
          data.dateNaissance = dateStr;
          print('✅ Date de naissance trouvée (alternative): $dateStr');
          break;
        }
      }
    }

    // Si numéro pas trouvé, chercher tous les numéros possibles
    if (data.numeroDocument == null) {
      print('🔍 Recherche alternative pour numéro de document...');

      // D'abord chercher format XX/XXXXXX
      final numeroSlashMatch = RegExp(
        r'(\d{2})\s*/\s*(\d{5,7})',
      ).firstMatch(text);
      if (numeroSlashMatch != null) {
        data.numeroDocument =
            '${numeroSlashMatch.group(1)}/${numeroSlashMatch.group(2)}';
        print('✅ Numéro trouvé (format XX/XXXXXX): ${data.numeroDocument}');
      } else {
        // Sinon chercher un numéro de 7-9 chiffres isolé
        final numeroSimpleMatch = RegExp(r'\b(\d{7,9})\b').firstMatch(text);
        if (numeroSimpleMatch != null) {
          data.numeroDocument = numeroSimpleMatch.group(1);
          print('✅ Numéro trouvé (7-9 chiffres): ${data.numeroDocument}');
        }
      }
    }

    // Recherche alternative pour le nom
    if (data.nom == null) {
      // Chercher une ligne avec seulement des majuscules (probablement le nom)
      for (final line in lines) {
        if (RegExp(r'^[A-Z]{3,}$').hasMatch(line.trim())) {
          data.nom = _cleanText(line);
          print('✅ Nom trouvé (alternative): ${data.nom}');
          break;
        }
      }
    }

    // Recherche de toutes les dates si date d'expiration non trouvée
    if (data.dateExpiration == null) {
      final allDates = _extractAllDates(text);
      if (allDates.isNotEmpty) {
        // Prendre la date la plus éloignée dans le futur (probablement l'expiration)
        final futureDates = allDates
            .where((d) => d.isAfter(DateTime.now()))
            .toList();
        if (futureDates.isNotEmpty) {
          futureDates.sort(
            (a, b) => b.compareTo(a),
          ); // Trier par ordre décroissant
          data.dateExpiration = futureDates.first;
          print(
            '✅ Date d\'expiration trouvée (alternative): ${data.dateExpiration}',
          );
        }
      }
    }

    print('📊 Résultat final:');
    print('  Nom: ${data.nom}');
    print('  Prénom: ${data.prenom}');
    print('  Numéro: ${data.numeroDocument}');
    print('  Date naissance: ${data.dateNaissance}');
    print('  Date expiration: ${data.dateExpiration}');

    return data;
  }

  /// Convertir une date string en DateTime
  DateTime? _parseDate(String dateStr) {
    try {
      final parts = dateStr.split(RegExp(r'[-/]'));
      if (parts.length == 3) {
        return DateTime(
          int.parse(parts[2]), // année
          int.parse(parts[1]), // mois
          int.parse(parts[0]), // jour
        );
      }
    } catch (e) {
      print('❌ Erreur parsing date: $e');
    }
    return null;
  }

  /// Extraire une date du texte
  DateTime? _extractDate(String text) {
    // Format DD/MM/YYYY ou DD-MM-YYYY ou DD.MM.YYYY
    final patterns = [
      RegExp(r'(\d{2})[/\-\.](\d{2})[/\-\.](\d{4})'),
      RegExp(r'(\d{2})\s+(\d{2})\s+(\d{4})'),
      // Format YYYY-MM-DD
      RegExp(r'(\d{4})[/\-\.](\d{2})[/\-\.](\d{2})'),
    ];

    for (final pattern in patterns) {
      final match = pattern.firstMatch(text);
      if (match != null) {
        try {
          if (match.group(1)!.length == 4) {
            // Format YYYY-MM-DD
            return DateTime(
              int.parse(match.group(1)!),
              int.parse(match.group(2)!),
              int.parse(match.group(3)!),
            );
          } else {
            // Format DD-MM-YYYY
            return DateTime(
              int.parse(match.group(3)!),
              int.parse(match.group(2)!),
              int.parse(match.group(1)!),
            );
          }
        } catch (e) {
          continue;
        }
      }
    }
    return null;
  }

  /// Extraire toutes les dates du texte
  List<DateTime> _extractAllDates(String text) {
    final dates = <DateTime>[];
    final lines = text.split('\n');

    for (final line in lines) {
      final date = _extractDate(line);
      if (date != null) {
        dates.add(date);
      }
    }

    return dates;
  }

  /// Nettoyer le texte extrait
  String _cleanText(String text) {
    return text.trim().replaceAll(RegExp(r'\s+'), ' ');
  }

  /// Libérer les ressources
  void dispose() {
    textRecognizer.close();
    faceDetector.close();
  }
}
