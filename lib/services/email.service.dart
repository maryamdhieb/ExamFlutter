import 'package:url_launcher/url_launcher.dart';

class EmailService {
  static final EmailService instance = EmailService._internal();
  EmailService._internal();

  // Envoyer un email de notification de validation de réservation
  Future<void> sendReservationValidationEmail({
    required String recipientEmail,
    required String recipientName,
    required String vehicleName,
    required String startDate,
    required String endDate,
    required String totalPrice,
  }) async {
    final subject = Uri.encodeComponent('Votre réservation a été validée ✅');
    final body = Uri.encodeComponent('''
Bonjour $recipientName,

Nous avons le plaisir de vous informer que votre réservation a été VALIDÉE avec succès ! ✅

📋 Détails de votre réservation :
━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
🚗 Véhicule : $vehicleName
📅 Début : $startDate
📅 Fin : $endDate
💰 Prix total : $totalPrice DT
━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━

Votre véhicule sera disponible à la date prévue. N'oubliez pas d'apporter votre permis de conduire valide lors de la récupération du véhicule.

Merci de votre confiance ! 🙏

Cordialement,
L'équipe de Location de Véhicules
    ''');

    final emailUrl = 'mailto:$recipientEmail?subject=$subject&body=$body';

    try {
      final Uri uri = Uri.parse(emailUrl);
      if (await canLaunchUrl(uri)) {
        await launchUrl(uri);
        print('📧 Email de validation envoyé à $recipientEmail');
      } else {
        print('❌ Impossible d\'envoyer l\'email à $recipientEmail');
        throw Exception('Impossible d\'ouvrir le client email');
      }
    } catch (e) {
      print('❌ Erreur lors de l\'envoi de l\'email: $e');
      rethrow;
    }
  }

  // Envoyer un email de notification de refus de réservation
  Future<void> sendReservationRejectionEmail({
    required String recipientEmail,
    required String recipientName,
    required String vehicleName,
    required String startDate,
    required String endDate,
  }) async {
    final subject = Uri.encodeComponent('Votre réservation a été refusée ❌');
    final body = Uri.encodeComponent('''
Bonjour $recipientName,

Nous sommes désolés de vous informer que votre réservation a été REFUSÉE. ❌

📋 Détails de la réservation :
━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
🚗 Véhicule : $vehicleName
📅 Période demandée : $startDate - $endDate
━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━

Raisons possibles :
• Le véhicule n'est pas disponible pour cette période
• Problème avec les documents fournis
• Autre contrainte administrative

N'hésitez pas à nous contacter pour plus d'informations ou pour faire une nouvelle demande de réservation pour une autre période ou un autre véhicule.

Cordialement,
L'équipe de Location de Véhicules
    ''');

    final emailUrl = 'mailto:$recipientEmail?subject=$subject&body=$body';

    try {
      final Uri uri = Uri.parse(emailUrl);
      if (await canLaunchUrl(uri)) {
        await launchUrl(uri);
        print('📧 Email de refus envoyé à $recipientEmail');
      } else {
        print('❌ Impossible d\'envoyer l\'email à $recipientEmail');
        throw Exception('Impossible d\'ouvrir le client email');
      }
    } catch (e) {
      print('❌ Erreur lors de l\'envoi de l\'email: $e');
      rethrow;
    }
  }

  // Envoyer un email simple (générique)
  Future<void> sendEmail({
    required String to,
    required String subject,
    required String body,
  }) async {
    final encodedSubject = Uri.encodeComponent(subject);
    final encodedBody = Uri.encodeComponent(body);
    final emailUrl = 'mailto:$to?subject=$encodedSubject&body=$encodedBody';

    try {
      final Uri uri = Uri.parse(emailUrl);
      if (await canLaunchUrl(uri)) {
        await launchUrl(uri);
        print('📧 Email envoyé à $to');
      } else {
        print('❌ Impossible d\'envoyer l\'email à $to');
        throw Exception('Impossible d\'ouvrir le client email');
      }
    } catch (e) {
      print('❌ Erreur lors de l\'envoi de l\'email: $e');
      rethrow;
    }
  }
}
