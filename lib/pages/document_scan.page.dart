import 'dart:typed_data';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../services/document_scanner.service.dart';

class DocumentScanPage extends StatefulWidget {
  const DocumentScanPage({super.key});

  @override
  State<DocumentScanPage> createState() => _DocumentScanPageState();
}

class _DocumentScanPageState extends State<DocumentScanPage> {
  final DocumentScannerService _scannerService = DocumentScannerService();
  final ImagePicker _picker = ImagePicker();

  // Contrôleurs pour la saisie manuelle (web)
  final TextEditingController _nomController = TextEditingController();
  final TextEditingController _prenomController = TextEditingController();
  final TextEditingController _numeroPermisController = TextEditingController();

  ScannedDocumentData? _scannedData;
  bool _isScanning = false;
  XFile? _imageFile;
  DateTime? _dateExpiration;

  @override
  void dispose() {
    _scannerService.dispose();
    _nomController.dispose();
    _prenomController.dispose();
    _numeroPermisController.dispose();
    super.dispose();
  }

  Future<void> _pickImageAndScan(ImageSource source) async {
    try {
      setState(() {
        _isScanning = true;
        _scannedData = null;
        _imageFile = null;
      });

      // Sélectionner l'image
      final XFile? image = await _picker.pickImage(
        source: source,
        imageQuality: 100,
      );

      if (image == null) {
        setState(() => _isScanning = false);
        return;
      }

      _imageFile = image;

      // Sur le web, ML Kit ne fonctionne pas
      // On affiche l'image et un formulaire de saisie manuelle
      if (kIsWeb) {
        setState(() {
          _isScanning = false;
          _scannedData = ScannedDocumentData(
            nom: '',
            prenom: '',
            numeroDocument: '',
            dateNaissance: null,
            dateExpiration: null,
            rawText: 'Saisie manuelle requise pour le web',
          );
        });

        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'ML Kit n\'est pas disponible sur le web. Veuillez saisir les informations manuellement.',
            ),
            backgroundColor: Colors.orange,
            duration: Duration(seconds: 4),
          ),
        );
        return;
      }

      // Sur mobile/desktop, utiliser ML Kit
      final scannedData = await _scannerService.scanDocument(image.path);

      setState(() {
        _scannedData = scannedData;
        _isScanning = false;
      });

      if (!mounted) return;

      // Afficher un message de succès
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Document scanné avec succès !',
            style: const TextStyle(color: Colors.white),
          ),
          backgroundColor: Colors.green,
        ),
      );
    } catch (e) {
      setState(() => _isScanning = false);

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Erreur: $e'), backgroundColor: Colors.red),
      );
    }
  }

  void _confirmAndSave() {
    // Sur web, utiliser les données du formulaire
    if (kIsWeb) {
      if (_nomController.text.isEmpty || _prenomController.text.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Veuillez remplir au moins le nom et le prénom'),
            backgroundColor: Colors.red,
          ),
        );
        return;
      }

      final data = {
        'nom': _nomController.text,
        'prenom': _prenomController.text,
        'numeroPermis': _numeroPermisController.text,
        'dateExpiration': _dateExpiration,
      };

      Navigator.pop(context, data);
      return;
    }

    // Sur mobile, utiliser les données scannées
    if (_scannedData != null) {
      Navigator.pop(context, _scannedData);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Scanner un document'),
        backgroundColor: const Color(0xFF1E88E5),
        foregroundColor: Colors.white,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Instructions
            Card(
              elevation: 2,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(
                          Icons.info_outline,
                          color: const Color(0xFF1E88E5),
                        ),
                        const SizedBox(width: 8),
                        const Text(
                          'Instructions',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    _buildInstruction(
                      'Assurez-vous que le document est bien éclairé',
                    ),
                    _buildInstruction('Prenez la photo en mode paysage'),
                    _buildInstruction('Évitez les reflets'),
                    _buildInstruction('Le texte doit être net et lisible'),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 24),

            // Boutons pour prendre une photo ou choisir depuis la galerie
            Row(
              children: [
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: _isScanning
                        ? null
                        : () => _pickImageAndScan(ImageSource.camera),
                    icon: const Icon(Icons.camera_alt),
                    label: const Text('Prendre une photo'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF1E88E5),
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 16),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: _isScanning
                        ? null
                        : () => _pickImageAndScan(ImageSource.gallery),
                    icon: const Icon(Icons.photo_library),
                    label: const Text('Galerie'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: const Color(0xFF1E88E5),
                      padding: const EdgeInsets.symmetric(vertical: 16),
                    ),
                  ),
                ),
              ],
            ),

            const SizedBox(height: 24),

            // Indicateur de chargement
            if (_isScanning)
              Center(
                child: Column(
                  children: [
                    const CircularProgressIndicator(),
                    const SizedBox(height: 16),
                    const Text(
                      'Analyse du document en cours...',
                      style: TextStyle(fontSize: 16),
                    ),
                  ],
                ),
              ),

            // Image scannée
            if (_imageFile != null && !_isScanning)
              Card(
                clipBehavior: Clip.antiAlias,
                child: FutureBuilder<Uint8List>(
                  future: _imageFile!.readAsBytes(),
                  builder: (context, snapshot) {
                    if (snapshot.hasData) {
                      return Image.memory(
                        snapshot.data!,
                        height: 200,
                        fit: BoxFit.cover,
                      );
                    }
                    return const SizedBox(
                      height: 200,
                      child: Center(child: CircularProgressIndicator()),
                    );
                  },
                ),
              ),

            if (_imageFile != null && !_isScanning) const SizedBox(height: 16),

            // Formulaire de saisie manuelle pour le web
            if (_imageFile != null && !_isScanning && kIsWeb)
              Card(
                elevation: 3,
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const Icon(Icons.edit, color: Colors.blue),
                          const SizedBox(width: 8),
                          const Text(
                            'Saisir les informations manuellement',
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                      const Divider(height: 24),
                      TextField(
                        controller: _nomController,
                        decoration: const InputDecoration(
                          labelText: 'Nom',
                          prefixIcon: Icon(Icons.person),
                          border: OutlineInputBorder(),
                        ),
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        controller: _prenomController,
                        decoration: const InputDecoration(
                          labelText: 'Prénom',
                          prefixIcon: Icon(Icons.person_outline),
                          border: OutlineInputBorder(),
                        ),
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        controller: _numeroPermisController,
                        decoration: const InputDecoration(
                          labelText: 'Numéro de permis',
                          prefixIcon: Icon(Icons.numbers),
                          border: OutlineInputBorder(),
                        ),
                      ),
                      const SizedBox(height: 12),
                      ListTile(
                        leading: const Icon(Icons.calendar_today),
                        title: Text(
                          _dateExpiration != null
                              ? 'Expiration: ${_dateExpiration!.day}/${_dateExpiration!.month}/${_dateExpiration!.year}'
                              : 'Date d\'expiration',
                        ),
                        trailing: const Icon(Icons.edit_calendar),
                        onTap: () async {
                          final date = await showDatePicker(
                            context: context,
                            initialDate: DateTime.now().add(
                              const Duration(days: 365),
                            ),
                            firstDate: DateTime.now(),
                            lastDate: DateTime.now().add(
                              const Duration(days: 3650),
                            ),
                          );
                          if (date != null) {
                            setState(() => _dateExpiration = date);
                          }
                        },
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(4),
                          side: const BorderSide(color: Colors.grey),
                        ),
                      ),
                    ],
                  ),
                ),
              ),

            // Résultats du scan (pour mobile uniquement)
            if (_scannedData != null && !_isScanning && !kIsWeb)
              Card(
                elevation: 3,
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(Icons.check_circle, color: Colors.green),
                          const SizedBox(width: 8),
                          const Text(
                            'Informations détectées',
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                      const Divider(height: 24),
                      
                      // Afficher la photo du visage extraite
                      if (_scannedData!.photoVisage != null) ...[
                        const Text(
                          'Photo du visage',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            color: Color(0xFF1E88E5),
                          ),
                        ),
                        const SizedBox(height: 8),
                        Center(
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(12),
                            child: Container(
                              decoration: BoxDecoration(
                                border: Border.all(
                                  color: const Color(0xFF1E88E5),
                                  width: 3,
                                ),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Image.memory(
                                _scannedData!.photoVisage!,
                                height: 150,
                                width: 150,
                                fit: BoxFit.cover,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 16),
                        const Divider(),
                        const SizedBox(height: 8),
                      ],
                      
                      _buildDataField(
                        'Nom',
                        _scannedData!.nom ?? 'Non détecté',
                        Icons.person,
                      ),
                      _buildDataField(
                        'Prénom',
                        _scannedData!.prenom ?? 'Non détecté',
                        Icons.person_outline,
                      ),
                      _buildDataField(
                        'Numéro de document',
                        _scannedData!.numeroDocument ?? 'Non détecté',
                        Icons.numbers,
                      ),
                      _buildDataField(
                        'Date d\'expiration',
                        _scannedData!.dateExpiration != null
                            ? _scannedData!.dateExpiration.toString().substring(
                                0,
                                10,
                              )
                            : 'Non détecté',
                        Icons.calendar_today,
                      ),
                      _buildDataField(
                        'Date de naissance',
                        _scannedData!.dateNaissance ?? 'Non détecté',
                        Icons.cake,
                      ),
                      const SizedBox(height: 16),
                      const Divider(),
                      const SizedBox(height: 8),
                      ExpansionTile(
                        title: const Text(
                          'Texte brut détecté',
                          style: TextStyle(fontSize: 14),
                        ),
                        children: [
                          Container(
                            padding: const EdgeInsets.all(12),
                            color: Colors.grey[100],
                            child: Text(
                              _scannedData!.rawText ?? '',
                              style: const TextStyle(
                                fontSize: 12,
                                fontFamily: 'monospace',
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),

            if (_scannedData != null && !_isScanning)
              const SizedBox(height: 24),

            // Boutons d'action
            if (_imageFile != null && !_isScanning)
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () => _pickImageAndScan(ImageSource.gallery),
                      icon: const Icon(Icons.refresh),
                      label: const Text('Rescanner'),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: const Color(0xFF1E88E5),
                        padding: const EdgeInsets.symmetric(vertical: 16),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: _confirmAndSave,
                      icon: const Icon(Icons.check),
                      label: const Text('Confirmer'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.green,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 16),
                      ),
                    ),
                  ),
                ],
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildInstruction(String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.check, size: 16, color: Colors.green),
          const SizedBox(width: 8),
          Expanded(child: Text(text, style: const TextStyle(fontSize: 14))),
        ],
      ),
    );
  }

  Widget _buildDataField(String label, String value, IconData icon) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 20, color: const Color(0xFF1E88E5)),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: TextStyle(fontSize: 12, color: Colors.grey[600]),
                ),
                const SizedBox(height: 4),
                Text(
                  value,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
