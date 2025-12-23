import 'package:flutter/material.dart';
import '../models/user.model.dart';
import '../models/vehicle.model.dart';
import '../models/location.model.dart';
import '../services/database.service.dart';
import 'vehicle_details.page.dart';
import 'document_scan.page.dart';

class DashboardPage extends StatefulWidget {
  final User currentUser;

  const DashboardPage({super.key, required this.currentUser});

  @override
  State<DashboardPage> createState() => _DashboardPageState();
}

class _DashboardPageState extends State<DashboardPage> {
  int _selectedIndex = 0;
  final _dbService = DatabaseService.instance;
  List<Vehicle> vehicles = [];
  List<Location> userLocations = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    setState(() {
      _isLoading = true;
    });

    try {
      // Charger les véhicules
      final loadedVehicles = await _dbService.getAllVehicles();

      // Supprimer les doublons basés sur l'ID
      final uniqueVehicles = <String, Vehicle>{};
      for (var vehicle in loadedVehicles) {
        if (vehicle.id != null) {
          uniqueVehicles[vehicle.id!] = vehicle;
        }
      }

      // Charger les locations de l'utilisateur
      final loadedLocations = await _dbService.getLocationsByUserId(
        widget.currentUser.id!,
      );

      setState(() {
        vehicles = uniqueVehicles.values.toList();
        userLocations = loadedLocations;
        _isLoading = false;
      });
    } catch (e) {
      print('Erreur lors du chargement des données: $e');
      setState(() {
        _isLoading = false;
      });
    }
  }

  // Méthode pour obtenir l'icône selon le type de véhicule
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

  // Méthode pour obtenir la couleur selon le type de véhicule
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

  // Méthode pour compter les véhicules par type
  int _countVehiclesByType(String type) {
    return vehicles
        .where((v) => v.type.toLowerCase() == type.toLowerCase())
        .length;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        elevation: 0,
        backgroundColor: const Color(0xFF1E88E5),
        title: const Text(
          'Location Véhicules',
          style: TextStyle(fontWeight: FontWeight.bold, color: Colors.white),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.notifications_outlined, color: Colors.white),
            onPressed: () {},
          ),
          IconButton(
            icon: const Icon(Icons.account_circle, color: Colors.white),
            onPressed: () {},
          ),
        ],
      ),
      body: _selectedIndex == 0
          ? _buildHomeTab()
          : _selectedIndex == 1
          ? _buildReservationsTab()
          : _buildProfileTab(),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _selectedIndex,
        onTap: (index) {
          setState(() {
            _selectedIndex = index;
          });
        },
        selectedItemColor: const Color(0xFF1E88E5),
        unselectedItemColor: Colors.grey,
        items: const [
          BottomNavigationBarItem(icon: Icon(Icons.home), label: 'Accueil'),
          BottomNavigationBarItem(
            icon: Icon(Icons.bookmark),
            label: 'Réservations',
          ),
          BottomNavigationBarItem(icon: Icon(Icons.person), label: 'Profil'),
        ],
      ),
    );
  }

  Widget _buildHomeTab() {
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header avec statistiques
          Container(
            width: double.infinity,
            decoration: const BoxDecoration(
              color: Color(0xFF1E88E5),
              borderRadius: BorderRadius.only(
                bottomLeft: Radius.circular(30),
                bottomRight: Radius.circular(30),
              ),
            ),
            child: Padding(
              padding: const EdgeInsets.all(20.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Bienvenue ! 👋',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Trouvez le véhicule parfait pour votre trajet',
                    style: TextStyle(color: Colors.white70, fontSize: 14),
                  ),
                  const SizedBox(height: 20),
                  // Barre de recherche
                  TextField(
                    decoration: InputDecoration(
                      hintText: 'Rechercher un véhicule...',
                      prefixIcon: const Icon(Icons.search),
                      filled: true,
                      fillColor: Colors.white,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(15),
                        borderSide: BorderSide.none,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(height: 20),

          // Catégories
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Catégories',
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 15),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      _buildCategoryCard(
                        'Voitures',
                        Icons.directions_car,
                        Colors.blue,
                        _countVehiclesByType('Voiture'),
                      ),
                      _buildCategoryCard(
                        'Motos',
                        Icons.two_wheeler,
                        Colors.orange,
                        _countVehiclesByType('Moto'),
                      ),
                      _buildCategoryCard(
                        'Utilitaires',
                        Icons.local_shipping,
                        Colors.green,
                        _countVehiclesByType('Utilitaire'),
                      ),
                      _buildCategoryCard(
                        'Bus',
                        Icons.directions_bus,
                        Colors.purple,
                        _countVehiclesByType('Bus'),
                      ),
                      _buildCategoryCard(
                        'Électriques',
                        Icons.electric_car,
                        Colors.teal,
                        _countVehiclesByType('Électrique'),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 25),

          // Véhicules disponibles
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Véhicules Disponibles',
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                ),
                TextButton(onPressed: () {}, child: const Text('Voir tout')),
              ],
            ),
          ),

          // Liste des véhicules
          ListView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            padding: const EdgeInsets.symmetric(horizontal: 20),
            itemCount: vehicles.length,
            itemBuilder: (context, index) {
              return _buildVehicleCard(vehicles[index]);
            },
          ),

          const SizedBox(height: 20),
        ],
      ),
    );
  }

  Widget _buildReservationsTab() {
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (userLocations.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.bookmark_border, size: 100, color: Colors.grey.shade300),
            const SizedBox(height: 20),
            Text(
              'Aucune réservation',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: Colors.grey.shade600,
              ),
            ),
            const SizedBox(height: 10),
            Text(
              'Vos réservations apparaîtront ici',
              style: TextStyle(fontSize: 14, color: Colors.grey.shade500),
            ),
          ],
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.all(20),
      itemCount: userLocations.length,
      itemBuilder: (context, index) {
        final location = userLocations[index];
        return _buildLocationCard(location);
      },
    );
  }

  Widget _buildLocationCard(Location location) {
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
      case 'En cours':
        statusColor = Colors.blue;
        statusIcon = Icons.hourglass_empty;
        break;
      case 'Terminée':
        statusColor = Colors.grey;
        statusIcon = Icons.done_all;
        break;
      case 'Annulée':
        statusColor = Colors.red.shade900;
        statusIcon = Icons.block;
        break;
      default:
        statusColor = Colors.grey;
        statusIcon = Icons.help_outline;
    }

    return Card(
      margin: const EdgeInsets.only(bottom: 15),
      elevation: 3,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
      child: Padding(
        padding: const EdgeInsets.all(15),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Text(
                    location.vehicleNom ?? 'Véhicule inconnu',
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
                    color: statusColor.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: statusColor, width: 1.5),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(statusIcon, size: 14, color: statusColor),
                      const SizedBox(width: 4),
                      Text(
                        location.statut,
                        style: TextStyle(
                          color: statusColor,
                          fontWeight: FontWeight.bold,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Icon(
                  Icons.calendar_today,
                  size: 16,
                  color: Colors.grey.shade600,
                ),
                const SizedBox(width: 5),
                Text(
                  'Du ${location.dateDebut.day}/${location.dateDebut.month}/${location.dateDebut.year}',
                  style: TextStyle(color: Colors.grey.shade700),
                ),
                const SizedBox(width: 10),
                Text(
                  'au ${location.dateFin.day}/${location.dateFin.month}/${location.dateFin.year}',
                  style: TextStyle(color: Colors.grey.shade700),
                ),
              ],
            ),
            const SizedBox(height: 5),
            Row(
              children: [
                Icon(Icons.access_time, size: 16, color: Colors.grey.shade600),
                const SizedBox(width: 5),
                Text(
                  '${location.nombreJours} jour${location.nombreJours > 1 ? 's' : ''}',
                  style: TextStyle(color: Colors.grey.shade700),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Prix total: ${location.prixTotal.toStringAsFixed(0)} DT',
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF1E88E5),
                  ),
                ),
                // Afficher le bouton Annuler pour "En attente" et "En cours" seulement
                if (location.statut == 'En attente' ||
                    location.statut == 'En cours')
                  TextButton.icon(
                    onPressed: () async {
                      final confirm = await showDialog<bool>(
                        context: context,
                        builder: (context) => AlertDialog(
                          title: const Text('Annuler la réservation'),
                          content: const Text(
                            'Êtes-vous sûr de vouloir annuler cette réservation ?',
                          ),
                          actions: [
                            TextButton(
                              onPressed: () => Navigator.pop(context, false),
                              child: const Text('Non'),
                            ),
                            ElevatedButton(
                              onPressed: () => Navigator.pop(context, true),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: Colors.red,
                                foregroundColor: Colors.white,
                              ),
                              child: const Text('Oui, annuler'),
                            ),
                          ],
                        ),
                      );

                      if (confirm == true) {
                        try {
                          // Trouver le véhicule associé à cette location
                          final vehicle = vehicles.firstWhere(
                            (v) => v.id == location.vehicleId,
                            orElse: () =>
                                throw Exception('Véhicule non trouvé'),
                          );

                          await _dbService.cancelLocation(
                            location.id!,
                            vehicle.id!,
                          );
                          await _loadData();

                          if (!mounted) return;

                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text(
                                'Réservation supprimée avec succès',
                              ),
                              backgroundColor: Colors.green,
                            ),
                          );
                        } catch (e) {
                          print('Erreur lors de l\'annulation: $e');
                          if (!mounted) return;

                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text('Erreur: $e'),
                              backgroundColor: Colors.red,
                            ),
                          );
                        }
                      }
                    },
                    icon: const Icon(Icons.cancel, size: 18),
                    label: const Text(
                      'Annuler',
                      style: TextStyle(color: Colors.red),
                    ),
                    style: TextButton.styleFrom(foregroundColor: Colors.red),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCategoryCard(
    String title,
    IconData icon,
    Color color,
    int count,
  ) {
    return Container(
      margin: const EdgeInsets.only(right: 15),
      child: InkWell(
        onTap: () {},
        child: Container(
          width: 120,
          padding: const EdgeInsets.all(15),
          decoration: BoxDecoration(
            color: color.withOpacity(0.1),
            borderRadius: BorderRadius.circular(15),
            border: Border.all(color: color.withOpacity(0.3)),
          ),
          child: Column(
            children: [
              Icon(icon, size: 40, color: color),
              const SizedBox(height: 10),
              Text(
                title,
                style: TextStyle(fontWeight: FontWeight.bold, color: color),
              ),
              const SizedBox(height: 5),
              Text(
                '$count disponibles',
                style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildVehicleCard(Vehicle vehicle) {
    final color = _getVehicleColor(vehicle.type);
    final icon = _getVehicleIcon(vehicle.type);

    return Container(
      margin: const EdgeInsets.only(bottom: 15),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(15),
        boxShadow: [
          BoxShadow(
            color: Colors.grey.shade200,
            blurRadius: 10,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(10),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Icône du véhicule
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: color.withOpacity(0.1),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icon, size: 35, color: color),
            ),
            const SizedBox(width: 10),
            // Informations
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    vehicle.nom,
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.bold,
                    ),
                    overflow: TextOverflow.ellipsis,
                    maxLines: 1,
                  ),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      Icon(
                        Icons.event_seat,
                        size: 14,
                        color: Colors.grey.shade600,
                      ),
                      const SizedBox(width: 3),
                      Text(
                        '${vehicle.nombrePlaces}p',
                        style: TextStyle(
                          fontSize: 11,
                          color: Colors.grey.shade600,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Icon(
                        Icons.settings,
                        size: 14,
                        color: Colors.grey.shade600,
                      ),
                      const SizedBox(width: 3),
                      Flexible(
                        child: Text(
                          vehicle.transmission,
                          style: TextStyle(
                            fontSize: 11,
                            color: Colors.grey.shade600,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      Flexible(
                        child: Text(
                          '${vehicle.prixParJour.toStringAsFixed(0)} DT/jour',
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.bold,
                            color: Color(0xFF1E88E5),
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      const SizedBox(width: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: vehicle.disponible
                              ? Colors.green.shade100
                              : Colors.red.shade100,
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: Text(
                          vehicle.disponible ? 'Disponible' : 'Loué',
                          style: TextStyle(
                            fontSize: 9,
                            fontWeight: FontWeight.bold,
                            color: vehicle.disponible
                                ? Colors.green.shade700
                                : Colors.red.shade700,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(width: 6),
            // Boutons d'action
            SizedBox(
              width: 80,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Bouton Voir détails
                  OutlinedButton(
                    onPressed: () async {
                      final result = await Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => VehicleDetailsPage(
                            vehicle: vehicle,
                            currentUser: widget.currentUser,
                          ),
                        ),
                      );

                      // Si une réservation a été faite, recharger les données
                      if (result == true) {
                        await _loadData();
                      }
                    },
                    style: OutlinedButton.styleFrom(
                      foregroundColor: const Color(0xFF1E88E5),
                      side: const BorderSide(color: Color(0xFF1E88E5)),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 4,
                        vertical: 6,
                      ),
                    ),
                    child: const Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.info_outline, size: 16),
                        SizedBox(height: 2),
                        Text('Détails', style: TextStyle(fontSize: 10)),
                      ],
                    ),
                  ),
                  const SizedBox(height: 6),
                  // Bouton Réserver
                  if (vehicle.disponible)
                    ElevatedButton(
                      onPressed: () {
                        _showReservationDialog(vehicle);
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF1E88E5),
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 4,
                          vertical: 6,
                        ),
                      ),
                      child: const Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.bookmark_add, size: 16),
                          SizedBox(height: 2),
                          Text('Réserver', style: TextStyle(fontSize: 10)),
                        ],
                      ),
                    )
                  else
                    ElevatedButton(
                      onPressed: null,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.grey,
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 4,
                          vertical: 6,
                        ),
                      ),
                      child: const Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.block, size: 16),
                          SizedBox(height: 2),
                          Text('Loué', style: TextStyle(fontSize: 10)),
                        ],
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showReservationDialog(Vehicle vehicle) async {
    DateTime? dateDebut;
    DateTime? dateFin;

    await showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) {
          return AlertDialog(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
            titlePadding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
            contentPadding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
            title: const Text(
              'Réservation',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // En-tête avec informations du véhicule
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: const Color(0xFF1E88E5).withOpacity(0.1),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          _getVehicleIcon(vehicle.type),
                          size: 28,
                          color: const Color(0xFF1E88E5),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                vehicle.nom,
                                style: const TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.bold,
                                ),
                                overflow: TextOverflow.ellipsis,
                              ),
                              const SizedBox(height: 2),
                              Text(
                                '${vehicle.prixParJour.toStringAsFixed(0)} DT/jour',
                                style: const TextStyle(
                                  fontSize: 13,
                                  color: Color(0xFF1E88E5),
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),

                  // Date de début
                  Card(
                    elevation: 1,
                    margin: EdgeInsets.zero,
                    child: ListTile(
                      dense: true,
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 4,
                      ),
                      leading: const Icon(
                        Icons.calendar_today,
                        color: Color(0xFF1E88E5),
                        size: 20,
                      ),
                      title: const Text(
                        'Date de début',
                        style: TextStyle(fontSize: 12),
                      ),
                      subtitle: Text(
                        dateDebut != null
                            ? '${dateDebut!.day}/${dateDebut!.month}/${dateDebut!.year}'
                            : 'Sélectionner',
                        style: TextStyle(
                          color: dateDebut != null ? Colors.black : Colors.grey,
                          fontWeight: dateDebut != null
                              ? FontWeight.w500
                              : FontWeight.normal,
                          fontSize: 13,
                        ),
                      ),
                      trailing: const Icon(Icons.arrow_forward_ios, size: 14),
                      onTap: () async {
                        final date = await showDatePicker(
                          context: context,
                          initialDate: DateTime.now(),
                          firstDate: DateTime.now(),
                          lastDate: DateTime.now().add(
                            const Duration(days: 365),
                          ),
                          builder: (context, child) {
                            return Theme(
                              data: Theme.of(context).copyWith(
                                colorScheme: const ColorScheme.light(
                                  primary: Color(0xFF1E88E5),
                                ),
                              ),
                              child: child!,
                            );
                          },
                        );
                        if (date != null) {
                          setDialogState(() {
                            dateDebut = date;
                            // Réinitialiser la date de fin si elle est avant la nouvelle date de début
                            if (dateFin != null && dateFin!.isBefore(date)) {
                              dateFin = null;
                            }
                          });
                        }
                      },
                    ),
                  ),

                  const SizedBox(height: 12),

                  // Date de fin
                  Card(
                    elevation: 1,
                    margin: EdgeInsets.zero,
                    child: ListTile(
                      dense: true,
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 4,
                      ),
                      leading: const Icon(
                        Icons.event,
                        color: Color(0xFF1E88E5),
                        size: 20,
                      ),
                      title: const Text(
                        'Date de fin',
                        style: TextStyle(fontSize: 12),
                      ),
                      subtitle: Text(
                        dateFin != null
                            ? '${dateFin!.day}/${dateFin!.month}/${dateFin!.year}'
                            : 'Sélectionner',
                        style: TextStyle(
                          color: dateFin != null ? Colors.black : Colors.grey,
                          fontWeight: dateFin != null
                              ? FontWeight.w500
                              : FontWeight.normal,
                          fontSize: 13,
                        ),
                      ),
                      trailing: const Icon(Icons.arrow_forward_ios, size: 14),
                      enabled: dateDebut != null,
                      onTap: dateDebut == null
                          ? null
                          : () async {
                              final date = await showDatePicker(
                                context: context,
                                initialDate: dateDebut!.add(
                                  const Duration(days: 1),
                                ),
                                firstDate: dateDebut!.add(
                                  const Duration(days: 1),
                                ),
                                lastDate: DateTime.now().add(
                                  const Duration(days: 365),
                                ),
                                builder: (context, child) {
                                  return Theme(
                                    data: Theme.of(context).copyWith(
                                      colorScheme: const ColorScheme.light(
                                        primary: Color(0xFF1E88E5),
                                      ),
                                    ),
                                    child: child!,
                                  );
                                },
                              );
                              if (date != null) {
                                setDialogState(() {
                                  dateFin = date;
                                });
                              }
                            },
                    ),
                  ),

                  const SizedBox(height: 12),

                  // Résumé de la réservation
                  if (dateDebut != null && dateFin != null) ...[
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [
                            const Color(0xFF1E88E5).withOpacity(0.1),
                            const Color(0xFF1565C0).withOpacity(0.1),
                          ],
                        ),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(
                          color: const Color(0xFF1E88E5).withOpacity(0.3),
                          width: 1.5,
                        ),
                      ),
                      child: Column(
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              const Text(
                                'Durée:',
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                              Text(
                                '${dateFin!.difference(dateDebut!).inDays} jour(s)',
                                style: const TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.bold,
                                  color: Color(0xFF1E88E5),
                                ),
                              ),
                            ],
                          ),
                          const Divider(height: 16),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              const Text(
                                'Prix/jour:',
                                style: TextStyle(fontSize: 12),
                              ),
                              Text(
                                '${vehicle.prixParJour.toStringAsFixed(0)} DT',
                                style: const TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 6),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              const Text(
                                'Total:',
                                style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              Text(
                                '${(dateFin!.difference(dateDebut!).inDays * vehicle.prixParJour).toStringAsFixed(0)} DT',
                                style: const TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold,
                                  color: Color(0xFF1E88E5),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 8),
                  ],

                  if (dateDebut == null || dateFin == null)
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: Colors.orange.shade50,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: Colors.orange.shade200),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            Icons.info_outline,
                            color: Colors.orange.shade700,
                            size: 18,
                          ),
                          const SizedBox(width: 8),
                          const Expanded(
                            child: Text(
                              'Sélectionner les dates',
                              style: TextStyle(fontSize: 12),
                            ),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                style: TextButton.styleFrom(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 8,
                  ),
                ),
                child: const Text('Annuler', style: TextStyle(fontSize: 13)),
              ),
              ElevatedButton(
                onPressed: dateDebut != null && dateFin != null
                    ? () async {
                        // Créer la location dans la base de données
                        final prixTotal =
                            dateFin!.difference(dateDebut!).inDays *
                            vehicle.prixParJour;
                        final location = Location(
                          userId: widget.currentUser.id!,
                          vehicleId: vehicle.id!,
                          dateDebut: dateDebut!,
                          dateFin: dateFin!,
                          prixTotal: prixTotal,
                          statut: 'En cours',
                        );

                        // Sauvegarder le ScaffoldMessenger avant de fermer le dialog
                        final scaffoldMessenger = ScaffoldMessenger.of(context);
                        final vehicleName = vehicle.nom;

                        try {
                          // Fermer le dialog AVANT la création
                          Navigator.pop(context);

                          await _dbService.createLocation(location);

                          // Recharger les données
                          await _loadData();

                          scaffoldMessenger.showSnackBar(
                            SnackBar(
                              content: Text(
                                '$vehicleName réservé avec succès !',
                              ),
                              backgroundColor: Colors.green,
                            ),
                          );
                        } catch (e) {
                          scaffoldMessenger.showSnackBar(
                            SnackBar(
                              content: Text(
                                'Erreur lors de la réservation: $e',
                              ),
                              backgroundColor: Colors.red,
                            ),
                          );
                        }
                      }
                    : null,
                style: ElevatedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 8,
                  ),
                  backgroundColor: dateDebut != null && dateFin != null
                      ? const Color(0xFF1E88E5)
                      : Colors.grey,
                  foregroundColor: Colors.white,
                  disabledBackgroundColor: Colors.grey.shade300,
                  disabledForegroundColor: Colors.grey.shade600,
                ),
                child: const Text('Confirmer', style: TextStyle(fontSize: 13)),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildProfileTab() {
    return SingleChildScrollView(
      child: Column(
        children: [
          // En-tête du profil
          Container(
            width: double.infinity,
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                colors: [Color(0xFF1E88E5), Color(0xFF1565C0)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
            ),
            padding: const EdgeInsets.all(30),
            child: Column(
              children: [
                const CircleAvatar(
                  radius: 50,
                  backgroundColor: Colors.white,
                  child: Icon(Icons.person, size: 60, color: Color(0xFF1E88E5)),
                ),
                const SizedBox(height: 15),
                Text(
                  '${widget.currentUser.prenom} ${widget.currentUser.nom}',
                  style: const TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  widget.currentUser.email,
                  style: const TextStyle(fontSize: 14, color: Colors.white70),
                ),
              ],
            ),
          ),

          // Informations du profil
          Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Informations personnelles',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 15),

                // Carte d'informations
                Card(
                  elevation: 2,
                  child: Column(
                    children: [
                      _buildInfoTile(
                        Icons.person_outline,
                        'Nom complet',
                        '${widget.currentUser.prenom} ${widget.currentUser.nom}',
                      ),
                      const Divider(height: 1),
                      _buildInfoTile(
                        Icons.email_outlined,
                        'Email',
                        widget.currentUser.email,
                      ),
                      if (widget.currentUser.telephone != null) ...[
                        const Divider(height: 1),
                        _buildInfoTile(
                          Icons.phone_outlined,
                          'Téléphone',
                          widget.currentUser.telephone!,
                        ),
                      ],
                      if (widget.currentUser.numeroPermis != null) ...[
                        const Divider(height: 1),
                        _buildInfoTile(
                          Icons.credit_card_outlined,
                          'Numéro de permis',
                          widget.currentUser.numeroPermis!,
                        ),
                      ],
                      if (widget.currentUser.dateExpirationPermis != null) ...[
                        const Divider(height: 1),
                        _buildInfoTile(
                          Icons.calendar_today_outlined,
                          'Expiration du permis',
                          '${widget.currentUser.dateExpirationPermis!.day}/${widget.currentUser.dateExpirationPermis!.month}/${widget.currentUser.dateExpirationPermis!.year}',
                        ),
                      ],
                    ],
                  ),
                ),

                const SizedBox(height: 25),

                // Bouton Scanner le permis
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    onPressed: () async {
                      final result = await Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => const DocumentScanPage(),
                        ),
                      );

                      if (result != null && result is Map<String, dynamic>) {
                        // Mettre à jour le profil avec les informations scannées
                        if (!mounted) return;

                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('Document scanné avec succès !'),
                            backgroundColor: Colors.green,
                          ),
                        );

                        // TODO: Mettre à jour l'utilisateur dans Firebase
                        // await _dbService.updateUser(...)
                        setState(() {
                          // Recharger les données
                        });
                      }
                    },
                    icon: const Icon(Icons.document_scanner),
                    label: const Text('Scanner mon permis de conduire'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF1E88E5),
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 15),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                  ),
                ),

                const SizedBox(height: 15),

                // Bouton Déconnexion
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    onPressed: () async {
                      await _dbService.logoutUser();
                      if (!mounted) return;
                      Navigator.pushReplacementNamed(context, '/');
                    },
                    icon: const Icon(Icons.logout),
                    label: const Text('Se déconnecter'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: Colors.red,
                      side: const BorderSide(color: Colors.red),
                      padding: const EdgeInsets.symmetric(vertical: 15),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                  ),
                ),

                const SizedBox(height: 30),

                // Statistiques
                const Text(
                  'Mes statistiques',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 15),

                Row(
                  children: [
                    Expanded(
                      child: _buildStatCard(
                        'Réservations',
                        userLocations.length.toString(),
                        Icons.bookmark_outline,
                        Colors.blue,
                      ),
                    ),
                    const SizedBox(width: 15),
                    Expanded(
                      child: _buildStatCard(
                        'En cours',
                        userLocations
                            .where((l) => l.statut == 'En cours')
                            .length
                            .toString(),
                        Icons.directions_car,
                        Colors.green,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInfoTile(IconData icon, String label, String value) {
    return ListTile(
      leading: Icon(icon, color: const Color(0xFF1E88E5)),
      title: Text(
        label,
        style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
      ),
      subtitle: Text(
        value,
        style: const TextStyle(
          fontSize: 16,
          fontWeight: FontWeight.w500,
          color: Colors.black87,
        ),
      ),
    );
  }

  Widget _buildStatCard(
    String label,
    String value,
    IconData icon,
    Color color,
  ) {
    return Card(
      elevation: 2,
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            Icon(icon, size: 40, color: color),
            const SizedBox(height: 10),
            Text(
              value,
              style: TextStyle(
                fontSize: 28,
                fontWeight: FontWeight.bold,
                color: color,
              ),
            ),
            const SizedBox(height: 5),
            Text(
              label,
              style: TextStyle(fontSize: 14, color: Colors.grey.shade600),
            ),
          ],
        ),
      ),
    );
  }
}
