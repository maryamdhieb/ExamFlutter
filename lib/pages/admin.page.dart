import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../models/user.model.dart' as models;
import '../models/vehicle.model.dart';
import '../models/location.model.dart';
import '../services/database.service.dart';
import '../services/email.service.dart';
import 'login.page.dart';

class AdminPage extends StatefulWidget {
  final models.User currentUser;

  const AdminPage({super.key, required this.currentUser});

  @override
  State<AdminPage> createState() => _AdminPageState();
}

class _AdminPageState extends State<AdminPage> {
  final DatabaseService _dbService = DatabaseService.instance;
  final EmailService _emailService = EmailService.instance;
  int _selectedIndex = 0;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Administration'),
        backgroundColor: const Color(0xFF1E88E5),
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            icon: const Icon(Icons.logout),
            tooltip: 'Déconnexion',
            onPressed: () async {
              await FirebaseAuth.instance.signOut();
              if (context.mounted) {
                Navigator.of(context).pushAndRemoveUntil(
                  MaterialPageRoute(builder: (context) => const LoginPage()),
                  (route) => false,
                );
              }
            },
          ),
        ],
      ),
      body: _buildBody(),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _selectedIndex,
        onTap: (index) => setState(() => _selectedIndex = index),
        selectedItemColor: const Color(0xFF1E88E5),
        items: const [
          BottomNavigationBarItem(
            icon: Icon(Icons.directions_car),
            label: 'Véhicules',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.assignment),
            label: 'Réservations',
          ),
        ],
      ),
    );
  }

  Widget _buildBody() {
    switch (_selectedIndex) {
      case 0:
        return _buildVehiclesTab();
      case 1:
        return _buildReservationsTab();
      default:
        return _buildVehiclesTab();
    }
  }

  // Tab Véhicules
  Widget _buildVehiclesTab() {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.all(16),
          child: ElevatedButton.icon(
            onPressed: () => _showAddVehicleDialog(),
            icon: const Icon(Icons.add),
            label: const Text('Ajouter un véhicule'),
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF1E88E5),
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
            ),
          ),
        ),
        Expanded(
          child: StreamBuilder<List<Vehicle>>(
            stream: _dbService.getVehiclesStream(),
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Center(child: CircularProgressIndicator());
              }

              if (!snapshot.hasData || snapshot.data!.isEmpty) {
                return const Center(child: Text('Aucun véhicule'));
              }

              return ListView.builder(
                padding: const EdgeInsets.all(16),
                itemCount: snapshot.data!.length,
                itemBuilder: (context, index) {
                  final vehicle = snapshot.data![index];
                  return Card(
                    margin: const EdgeInsets.only(bottom: 12),
                    child: ListTile(
                      leading: CircleAvatar(
                        backgroundColor: const Color(0xFF1E88E5),
                        child: Icon(
                          _getVehicleIcon(vehicle.type),
                          color: Colors.white,
                        ),
                      ),
                      title: Text(
                        vehicle.nom,
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                      subtitle: Text(
                        '${vehicle.type} • ${vehicle.prixParJour.toStringAsFixed(0)} DT/jour',
                      ),
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          IconButton(
                            icon: const Icon(Icons.edit, color: Colors.blue),
                            onPressed: () => _showEditVehicleDialog(vehicle),
                          ),
                          IconButton(
                            icon: const Icon(Icons.delete, color: Colors.red),
                            onPressed: () => _deleteVehicle(vehicle),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              );
            },
          ),
        ),
      ],
    );
  }

  // Tab Réservations
  Widget _buildReservationsTab() {
    return StreamBuilder<List<Location>>(
      stream: _dbService.getAllLocationsStream(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }

        if (!snapshot.hasData || snapshot.data!.isEmpty) {
          return const Center(child: Text('Aucune réservation'));
        }

        return ListView.builder(
          padding: const EdgeInsets.all(16),
          itemCount: snapshot.data!.length,
          itemBuilder: (context, index) {
            final location = snapshot.data![index];
            return _buildReservationCard(location);
          },
        );
      },
    );
  }

  Widget _buildReservationCard(Location location) {
    return FutureBuilder<Map<String, dynamic>>(
      future: _getReservationDetails(location),
      builder: (context, snapshot) {
        if (!snapshot.hasData) {
          return const Card(
            child: Padding(
              padding: EdgeInsets.all(16),
              child: Center(child: CircularProgressIndicator()),
            ),
          );
        }

        final data = snapshot.data!;
        final vehicleName =
            data['vehicleName'] as String? ?? 'Véhicule inconnu';
        final userName = data['userName'] as String? ?? 'Utilisateur inconnu';
        final userEmail = data['userEmail'] as String? ?? '';

        Color statusColor;
        IconData statusIcon;
        switch (location.statut) {
          case 'En attente':
            statusColor = Colors.orange;
            statusIcon = Icons.pending;
            break;
          case 'Validée':
            statusColor = Colors.green;
            statusIcon = Icons.check_circle;
            break;
          case 'Refusée':
            statusColor = Colors.red;
            statusIcon = Icons.cancel;
            break;
          default:
            statusColor = Colors.blue;
            statusIcon = Icons.info;
        }

        return Card(
          margin: const EdgeInsets.only(bottom: 12),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(statusIcon, color: statusColor, size: 24),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        vehicleName,
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: statusColor.withOpacity(0.2),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: statusColor),
                      ),
                      child: Text(
                        location.statut,
                        style: TextStyle(
                          color: statusColor,
                          fontWeight: FontWeight.bold,
                          fontSize: 12,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                _buildInfoRow(Icons.person, 'Client', userName),
                if (userEmail.isNotEmpty)
                  _buildInfoRow(Icons.email, 'Email', userEmail),
                _buildInfoRow(
                  Icons.event,
                  'Période',
                  '${_formatDate(location.dateDebut)} → ${_formatDate(location.dateFin)}',
                ),
                _buildInfoRow(
                  Icons.access_time,
                  'Durée',
                  '${location.dateFin.difference(location.dateDebut).inDays} jour(s)',
                ),
                _buildInfoRow(
                  Icons.attach_money,
                  'Total',
                  '${location.prixTotal.toStringAsFixed(0)} DT',
                ),
                // Boutons pour "En attente"
                if (location.statut == 'En attente') ...[
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Expanded(
                        child: ElevatedButton.icon(
                          onPressed: () =>
                              _updateReservationStatus(location, 'Validée'),
                          icon: const Icon(Icons.check),
                          label: const Text('Valider'),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.green,
                            foregroundColor: Colors.white,
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: ElevatedButton.icon(
                          onPressed: () =>
                              _updateReservationStatus(location, 'Refusée'),
                          icon: const Icon(Icons.close),
                          label: const Text('Refuser'),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.red,
                            foregroundColor: Colors.white,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
                // Bouton pour corriger "En cours" → "En attente" (anciennes réservations)
                if (location.statut == 'En cours') ...[
                  const SizedBox(height: 16),
                  ElevatedButton.icon(
                    onPressed: () =>
                        _updateReservationStatus(location, 'En attente'),
                    icon: const Icon(Icons.pending_actions),
                    label: const Text('Mettre en attente de validation'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.orange,
                      foregroundColor: Colors.white,
                    ),
                  ),
                ],
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildInfoRow(IconData icon, String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Icon(icon, size: 20, color: Colors.grey[600]),
          const SizedBox(width: 8),
          Text(
            '$label: ',
            style: TextStyle(
              fontWeight: FontWeight.w500,
              color: Colors.grey[700],
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
          ),
        ],
      ),
    );
  }

  Future<Map<String, dynamic>> _getReservationDetails(Location location) async {
    final vehicle = await _dbService.getVehicleById(location.vehicleId);
    final user = await _dbService.getUserById(location.userId);

    return {
      'vehicleName': vehicle?.nom,
      'userName': user?.nom,
      'userEmail': user?.email,
    };
  }

  String _formatDate(DateTime date) {
    return '${date.day.toString().padLeft(2, '0')}/${date.month.toString().padLeft(2, '0')}/${date.year}';
  }

  IconData _getVehicleIcon(String type) {
    switch (type.toLowerCase()) {
      case 'voiture':
        return Icons.directions_car;
      case 'moto':
        return Icons.two_wheeler;
      case 'camion':
        return Icons.local_shipping;
      case 'bus':
        return Icons.directions_bus;
      default:
        return Icons.directions_car;
    }
  }

  // Ajouter un véhicule
  void _showAddVehicleDialog() {
    final nomController = TextEditingController();
    final prixController = TextEditingController();
    String selectedType = 'Voiture';

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Ajouter un véhicule'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: nomController,
                decoration: const InputDecoration(
                  labelText: 'Nom du véhicule',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 16),
              DropdownButtonFormField<String>(
                value: selectedType,
                decoration: const InputDecoration(
                  labelText: 'Type',
                  border: OutlineInputBorder(),
                ),
                items: ['Voiture', 'Moto', 'Camion', 'Bus']
                    .map(
                      (type) =>
                          DropdownMenuItem(value: type, child: Text(type)),
                    )
                    .toList(),
                onChanged: (value) {
                  selectedType = value!;
                },
              ),
              const SizedBox(height: 16),
              TextField(
                controller: prixController,
                decoration: const InputDecoration(
                  labelText: 'Prix par jour (DT)',
                  border: OutlineInputBorder(),
                ),
                keyboardType: TextInputType.number,
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Annuler'),
          ),
          ElevatedButton(
            onPressed: () async {
              if (nomController.text.isEmpty || prixController.text.isEmpty) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Veuillez remplir tous les champs'),
                    backgroundColor: Colors.red,
                  ),
                );
                return;
              }

              final vehicle = Vehicle(
                nom: nomController.text,
                type: selectedType,
                prixParJour: double.parse(prixController.text),
                nombrePlaces: 5, // Valeur par défaut
                transmission: 'Manuelle', // Valeur par défaut
                disponible: true,
              );

              try {
                await _dbService.createVehicle(vehicle);
                if (context.mounted) {
                  Navigator.pop(context);
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Véhicule ajouté avec succès'),
                      backgroundColor: Colors.green,
                    ),
                  );
                }
              } catch (e) {
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text('Erreur: $e'),
                      backgroundColor: Colors.red,
                    ),
                  );
                }
              }
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF1E88E5),
              foregroundColor: Colors.white,
            ),
            child: const Text('Ajouter'),
          ),
        ],
      ),
    );
  }

  // Modifier un véhicule
  void _showEditVehicleDialog(Vehicle vehicle) {
    final nomController = TextEditingController(text: vehicle.nom);
    final prixController = TextEditingController(
      text: vehicle.prixParJour.toString(),
    );
    // Capitaliser le type pour correspondre aux options du dropdown
    String selectedType =
        vehicle.type.substring(0, 1).toUpperCase() +
        vehicle.type.substring(1).toLowerCase();
    // S'assurer que le type est dans la liste
    if (!['Voiture', 'Moto', 'Camion', 'Bus'].contains(selectedType)) {
      selectedType = 'Voiture';
    }

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Modifier le véhicule'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: nomController,
                decoration: const InputDecoration(
                  labelText: 'Nom du véhicule',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 16),
              DropdownButtonFormField<String>(
                value: selectedType,
                decoration: const InputDecoration(
                  labelText: 'Type',
                  border: OutlineInputBorder(),
                ),
                items: ['Voiture', 'Moto', 'Camion', 'Bus']
                    .map(
                      (type) =>
                          DropdownMenuItem(value: type, child: Text(type)),
                    )
                    .toList(),
                onChanged: (value) {
                  selectedType = value!;
                },
              ),
              const SizedBox(height: 16),
              TextField(
                controller: prixController,
                decoration: const InputDecoration(
                  labelText: 'Prix par jour (DT)',
                  border: OutlineInputBorder(),
                ),
                keyboardType: TextInputType.number,
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Annuler'),
          ),
          ElevatedButton(
            onPressed: () async {
              if (nomController.text.isEmpty || prixController.text.isEmpty) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Veuillez remplir tous les champs'),
                    backgroundColor: Colors.red,
                  ),
                );
                return;
              }

              final updatedVehicle = Vehicle(
                id: vehicle.id,
                nom: nomController.text,
                type: selectedType,
                prixParJour: double.parse(prixController.text),
                nombrePlaces: vehicle.nombrePlaces,
                transmission: vehicle.transmission,
                disponible: vehicle.disponible,
                description: vehicle.description,
                marque: vehicle.marque,
                modele: vehicle.modele,
                annee: vehicle.annee,
              );

              try {
                await _dbService.updateVehicle(updatedVehicle);
                if (context.mounted) {
                  Navigator.pop(context);
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Véhicule modifié avec succès'),
                      backgroundColor: Colors.green,
                    ),
                  );
                }
              } catch (e) {
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text('Erreur: $e'),
                      backgroundColor: Colors.red,
                    ),
                  );
                }
              }
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF1E88E5),
              foregroundColor: Colors.white,
            ),
            child: const Text('Modifier'),
          ),
        ],
      ),
    );
  }

  // Supprimer un véhicule
  void _deleteVehicle(Vehicle vehicle) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Supprimer le véhicule'),
        content: Text('Voulez-vous vraiment supprimer "${vehicle.nom}" ?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Annuler'),
          ),
          ElevatedButton(
            onPressed: () async {
              try {
                await _dbService.deleteVehicle(vehicle.id!);
                if (context.mounted) {
                  Navigator.pop(context);
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Véhicule supprimé avec succès'),
                      backgroundColor: Colors.green,
                    ),
                  );
                }
              } catch (e) {
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text('Erreur: $e'),
                      backgroundColor: Colors.red,
                    ),
                  );
                }
              }
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
              foregroundColor: Colors.white,
            ),
            child: const Text('Supprimer'),
          ),
        ],
      ),
    );
  }

  // Mettre à jour le statut d'une réservation
  void _updateReservationStatus(Location location, String newStatus) async {
    try {
      // Récupérer les informations complètes avant la mise à jour
      final user = await _dbService.getUserById(location.userId);
      final vehicle = await _dbService.getVehicleById(location.vehicleId);

      final updatedLocation = Location(
        id: location.id,
        userId: location.userId,
        vehicleId: location.vehicleId,
        dateDebut: location.dateDebut,
        dateFin: location.dateFin,
        prixTotal: location.prixTotal,
        statut: newStatus,
      );

      await _dbService.updateLocation(updatedLocation);

      // Envoyer l'email de notification
      if (user != null && vehicle != null) {
        final startDate = _formatDate(location.dateDebut);
        final endDate = _formatDate(location.dateFin);

        if (newStatus == 'Validée') {
          try {
            await _emailService.sendReservationValidationEmail(
              recipientEmail: user.email,
              recipientName: '${user.prenom} ${user.nom}',
              vehicleName: vehicle.nom,
              startDate: startDate,
              endDate: endDate,
              totalPrice: location.prixTotal.toStringAsFixed(0),
            );
            print('📧 Email de validation envoyé à ${user.email}');
          } catch (emailError) {
            print('⚠️ Impossible d\'envoyer l\'email: $emailError');
            // On continue quand même, l'email n'est pas critique
          }
        } else if (newStatus == 'Refusée') {
          try {
            await _emailService.sendReservationRejectionEmail(
              recipientEmail: user.email,
              recipientName: '${user.prenom} ${user.nom}',
              vehicleName: vehicle.nom,
              startDate: startDate,
              endDate: endDate,
            );
            print('📧 Email de refus envoyé à ${user.email}');
          } catch (emailError) {
            print('⚠️ Impossible d\'envoyer l\'email: $emailError');
            // On continue quand même, l'email n'est pas critique
          }
        }
      }

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Réservation $newStatus${user != null ? " • Email envoyé à ${user.email}" : ""}',
            ),
            backgroundColor: newStatus == 'Validée' ? Colors.green : Colors.red,
            duration: const Duration(seconds: 3),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Erreur: $e'), backgroundColor: Colors.red),
        );
      }
    }
  }
}
