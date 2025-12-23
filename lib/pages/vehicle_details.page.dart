import 'package:flutter/material.dart';
import '../models/vehicle.model.dart';
import '../models/user.model.dart';
import '../models/location.model.dart';
import '../services/database.service.dart';

class VehicleDetailsPage extends StatefulWidget {
  final Vehicle vehicle;
  final User currentUser;

  const VehicleDetailsPage({
    super.key,
    required this.vehicle,
    required this.currentUser,
  });

  @override
  State<VehicleDetailsPage> createState() => _VehicleDetailsPageState();
}

class _VehicleDetailsPageState extends State<VehicleDetailsPage> {
  final _dbService = DatabaseService.instance;

  IconData _getVehicleIcon(String type) {
    switch (type.toLowerCase()) {
      case 'voiture':
        return Icons.directions_car;
      case 'moto':
        return Icons.two_wheeler;
      case 'utilitaire':
        return Icons.local_shipping;
      case 'bus':
        return Icons.directions_bus;
      case 'électrique':
        return Icons.electric_car;
      case 'suv':
        return Icons.directions_car;
      default:
        return Icons.directions_car;
    }
  }

  Color _getVehicleColor(String type) {
    switch (type.toLowerCase()) {
      case 'voiture':
        return Colors.blue;
      case 'moto':
        return Colors.orange;
      case 'utilitaire':
        return Colors.green;
      case 'bus':
        return Colors.purple;
      case 'électrique':
        return Colors.teal;
      case 'suv':
        return Colors.indigo;
      default:
        return Colors.blue;
    }
  }

  void _showReservationDialog() async {
    DateTime? dateDebut;
    DateTime? dateFin;

    await showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
        title: const Text('Réservation'),
        content: StatefulBuilder(
          builder: (context, setState) {
            return SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    'Véhicule: ${widget.vehicle.nom}',
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                  Text(
                    'Prix: ${widget.vehicle.prixParJour.toStringAsFixed(0)} DT/jour',
                  ),
                  const SizedBox(height: 20),
                  ListTile(
                    title: const Text('Date début'),
                    subtitle: Text(
                      dateDebut != null
                          ? '${dateDebut!.day}/${dateDebut!.month}/${dateDebut!.year}'
                          : 'Sélectionner',
                    ),
                    trailing: const Icon(Icons.calendar_today),
                    onTap: () async {
                      final date = await showDatePicker(
                        context: context,
                        initialDate: DateTime.now(),
                        firstDate: DateTime.now(),
                        lastDate: DateTime.now().add(const Duration(days: 365)),
                      );
                      if (date != null) {
                        setState(() {
                          dateDebut = date;
                        });
                      }
                    },
                  ),
                  ListTile(
                    title: const Text('Date fin'),
                    subtitle: Text(
                      dateFin != null
                          ? '${dateFin!.day}/${dateFin!.month}/${dateFin!.year}'
                          : 'Sélectionner',
                    ),
                    trailing: const Icon(Icons.calendar_today),
                    onTap: () async {
                      final date = await showDatePicker(
                        context: context,
                        initialDate: dateDebut ?? DateTime.now(),
                        firstDate: dateDebut ?? DateTime.now(),
                        lastDate: DateTime.now().add(const Duration(days: 365)),
                      );
                      if (date != null) {
                        setState(() {
                          dateFin = date;
                        });
                      }
                    },
                  ),
                  if (dateDebut != null && dateFin != null) ...[
                    const SizedBox(height: 10),
                    Text(
                      'Durée: ${dateFin!.difference(dateDebut!).inDays + 1} jours',
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                    Text(
                      'Total: ${((dateFin!.difference(dateDebut!).inDays + 1) * widget.vehicle.prixParJour).toStringAsFixed(0)} DT',
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF1E88E5),
                        fontSize: 18,
                      ),
                    ),
                  ],
                ],
              ),
            );
          },
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Annuler'),
          ),
          ElevatedButton(
            onPressed: dateDebut != null && dateFin != null
                ? () async {
                    Navigator.pop(context);

                    // Créer la location dans la base de données
                    final prixTotal =
                        (dateFin!.difference(dateDebut!).inDays + 1) *
                        widget.vehicle.prixParJour;
                    final location = Location(
                      userId: widget.currentUser.id!,
                      vehicleId: widget.vehicle.id!,
                      dateDebut: dateDebut!,
                      dateFin: dateFin!,
                      prixTotal: prixTotal,
                      statut: 'En cours',
                    );

                    await _dbService.createLocation(location);

                    if (!mounted) return;

                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(
                          '${widget.vehicle.nom} réservé avec succès !',
                        ),
                        backgroundColor: Colors.green,
                      ),
                    );

                    // Retourner au dashboard
                    Navigator.pop(context, true);
                  }
                : null,
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF1E88E5),
              foregroundColor: Colors.white,
            ),
            child: const Text('Confirmer'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final color = _getVehicleColor(widget.vehicle.type);
    final icon = _getVehicleIcon(widget.vehicle.type);

    return Scaffold(
      appBar: AppBar(
        elevation: 0,
        backgroundColor: const Color(0xFF1E88E5),
        title: Text(
          widget.vehicle.nom,
          style: const TextStyle(
            fontWeight: FontWeight.bold,
            color: Colors.white,
          ),
        ),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.white),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header avec icône
            Container(
              width: double.infinity,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [const Color(0xFF1E88E5), color],
                ),
              ),
              child: Column(
                children: [
                  const SizedBox(height: 30),
                  Container(
                    padding: const EdgeInsets.all(30),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      shape: BoxShape.circle,
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.2),
                          blurRadius: 20,
                          offset: const Offset(0, 10),
                        ),
                      ],
                    ),
                    child: Icon(icon, size: 80, color: color),
                  ),
                  const SizedBox(height: 20),
                  Text(
                    widget.vehicle.nom,
                    style: const TextStyle(
                      fontSize: 28,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: widget.vehicle.disponible
                          ? Colors.green
                          : Colors.red,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      widget.vehicle.disponible ? 'Disponible' : 'Loué',
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  const SizedBox(height: 30),
                ],
              ),
            ),

            // Prix
            Container(
              margin: const EdgeInsets.all(20),
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: const Color(0xFF1E88E5).withOpacity(0.1),
                borderRadius: BorderRadius.circular(15),
                border: Border.all(color: const Color(0xFF1E88E5), width: 2),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(
                    Icons.monetization_on,
                    size: 30,
                    color: Color(0xFF1E88E5),
                  ),
                  const SizedBox(width: 10),
                  Text(
                    '${widget.vehicle.prixParJour.toStringAsFixed(0)} DT / jour',
                    style: const TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF1E88E5),
                    ),
                  ),
                ],
              ),
            ),

            // Informations principales
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Caractéristiques',
                    style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 15),
                  _buildInfoCard(
                    Icons.category,
                    'Type',
                    widget.vehicle.type,
                    color,
                  ),
                  _buildInfoCard(
                    Icons.event_seat,
                    'Places',
                    '${widget.vehicle.nombrePlaces} places',
                    color,
                  ),
                  _buildInfoCard(
                    Icons.settings,
                    'Transmission',
                    widget.vehicle.transmission,
                    color,
                  ),
                  if (widget.vehicle.marque != null)
                    _buildInfoCard(
                      Icons.branding_watermark,
                      'Marque',
                      widget.vehicle.marque!,
                      color,
                    ),
                  if (widget.vehicle.modele != null)
                    _buildInfoCard(
                      Icons.confirmation_number,
                      'Modèle',
                      widget.vehicle.modele!,
                      color,
                    ),
                  if (widget.vehicle.annee != null)
                    _buildInfoCard(
                      Icons.calendar_today,
                      'Année',
                      widget.vehicle.annee.toString(),
                      color,
                    ),
                ],
              ),
            ),

            // Description
            if (widget.vehicle.description != null) ...[
              Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Description',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Container(
                      padding: const EdgeInsets.all(15),
                      decoration: BoxDecoration(
                        color: Colors.grey.shade100,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        widget.vehicle.description!,
                        style: TextStyle(
                          fontSize: 14,
                          color: Colors.grey.shade700,
                          height: 1.5,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],

            const SizedBox(height: 100), // Espace pour le bouton flottant
          ],
        ),
      ),
      bottomNavigationBar: widget.vehicle.disponible
          ? Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: Colors.white,
                boxShadow: [
                  BoxShadow(
                    color: Colors.grey.shade300,
                    blurRadius: 10,
                    offset: const Offset(0, -5),
                  ),
                ],
              ),
              child: ElevatedButton.icon(
                onPressed: _showReservationDialog,
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF1E88E5),
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 15),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                icon: const Icon(Icons.bookmark_add),
                label: const Text(
                  'Réserver ce véhicule',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
              ),
            )
          : Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: Colors.white,
                boxShadow: [
                  BoxShadow(
                    color: Colors.grey.shade300,
                    blurRadius: 10,
                    offset: const Offset(0, -5),
                  ),
                ],
              ),
              child: ElevatedButton.icon(
                onPressed: null,
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.grey,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 15),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                icon: const Icon(Icons.block),
                label: const Text(
                  'Véhicule non disponible',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
              ),
            ),
    );
  }

  Widget _buildInfoCard(
    IconData icon,
    String label,
    String value,
    Color color,
  ) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey.shade200),
        boxShadow: [
          BoxShadow(
            color: Colors.grey.shade100,
            blurRadius: 5,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: color.withOpacity(0.1),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, color: color, size: 24),
          ),
          const SizedBox(width: 15),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
              ),
              const SizedBox(height: 3),
              Text(
                value,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
