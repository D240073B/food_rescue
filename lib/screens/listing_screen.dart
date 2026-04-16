import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:geolocator/geolocator.dart';
import 'package:shared_preferences/shared_preferences.dart'; 
import 'package:food_rescue/models/donation.dart';
import 'package:food_rescue/services/firestore_service.dart';
import 'package:food_rescue/services/location_service.dart';
import 'package:intl/intl.dart';

class ListingScreen extends StatefulWidget {
  const ListingScreen({super.key});

  @override
  State<ListingScreen> createState() => _ListingScreenState();
}

class _ListingScreenState extends State<ListingScreen> {
  final FirestoreService _firestoreService = FirestoreService();
  final LocationService _locationService = LocationService();

  Position? _userPosition;
  String _activeFilter = 'all';

  
  double _prefDistance = 50.0; 
  bool _prefHalal = false;
  bool _prefVegetarian = false;

  final Map<String, String> _filters = {
    'all': 'All',
    'available': 'Available',
    'reserved': 'Reserved',
    'pickedUp': 'Picked Up',
  };

  @override
  void initState() {
    super.initState();
    _fetchLocation();
    _loadUserPreferences(); 
  }

  
  Future<void> _loadUserPreferences() async {
    final prefs = await SharedPreferences.getInstance();
    if (!mounted) return;
    setState(() {
      _prefDistance = prefs.getDouble('pref_distance') ?? 50.0;
      _prefHalal = prefs.getBool('pref_halal') ?? false;
      _prefVegetarian = prefs.getBool('pref_vegetarian') ?? false;
    });
  }

  Future<void> _fetchLocation() async {
    try {
      final pos = await _locationService.getCurrentLocation();
      if (!mounted) return;
      setState(() => _userPosition = pos);
    } catch (_) {}
  }

  String _formatDist(double lat, double lng) {
    if (_userPosition == null) return '';
    final km = _locationService.calculateDistanceKm(
      _userPosition!.latitude, _userPosition!.longitude, lat, lng,
    );
    if (km < 1) return '${(km * 1000).toInt()} m';
    return '${km.toStringAsFixed(1)} km';
  }

  Stream<QuerySnapshot> _getStream() {
    if (_activeFilter == 'all') return _firestoreService.getDonations();
    return _firestoreService.getDonationsByStatus(_activeFilter);
  }

  Future<void> _markPickedUp(String id) async {
    await _firestoreService.updateDonationStatus(id, DonationStatus.pickedUp);
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('✅ Marked as picked up!'),
          backgroundColor: Color(0xFF22C55E),
        ),
      );
    }
  }

  Future<void> _markReserved(String id) async {
    await _firestoreService.updateDonationStatus(id, DonationStatus.reserved);
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('🔒 Donation reserved!'),
          backgroundColor: Color(0xFFF59E0B),
        ),
      );
    }
  }

  // ─────────────────────────────────────────────
  //  DELETE
  // ─────────────────────────────────────────────
  Future<void> _deleteDonation(String docId) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFF1A2332),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        title: const Text('Delete Donation',
            style: TextStyle(color: Colors.white)),
        content: const Text(
            'Are you sure you want to permanently delete this donation?',
            style: TextStyle(color: Colors.white60)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel',
                style: TextStyle(color: Colors.white54)),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Delete',
                style: TextStyle(color: Color(0xFFEF4444))),
          ),
        ],
      ),
    );
    if (confirm == true) {
      await _firestoreService.deleteDonation(docId);
    }
  }

  

  IconData _categoryIcon(FoodCategory cat) {
    switch (cat) {
      case FoodCategory.cooked:
        return Icons.restaurant;
      case FoodCategory.raw:
        return Icons.grass;
      case FoodCategory.packaged:
        return Icons.inventory_2;
      case FoodCategory.beverages:
        return Icons.local_drink;
      case FoodCategory.bakery:
        return Icons.bakery_dining;
    }
  }

  Color _statusColor(DonationStatus status) {
    switch (status) {
      case DonationStatus.available:
        return const Color(0xFF22C55E);
      case DonationStatus.reserved:
        return const Color(0xFFF59E0B);
      case DonationStatus.pickedUp:
        return const Color(0xFF3B82F6);
      case DonationStatus.expired:
        return const Color(0xFFEF4444);
    }
  }

  Color _expiryColor(DateTime? expiry) {
    if (expiry == null) return Colors.white30;
    final hours = expiry.difference(DateTime.now()).inHours;
    if (hours <= 0) return const Color(0xFFEF4444);
    if (hours <= 3) return const Color(0xFFEF4444);
    if (hours <= 12) return const Color(0xFFF59E0B);
    return const Color(0xFF22C55E);
  }

  String _expiryText(DateTime? expiry) {
    if (expiry == null) return 'No expiry';
    final diff = expiry.difference(DateTime.now());
    if (diff.isNegative) return 'Expired';
    if (diff.inHours < 1) return '${diff.inMinutes}m left';
    if (diff.inHours < 24) return '${diff.inHours}h left';
    return '${diff.inDays}d left';
  }

  String _formatTime(DateTime? dt) {
    if (dt == null) return '';
    return DateFormat('d MMM, h:mm a').format(dt);
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 56, 20, 0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Listings',
                  style: TextStyle(
                      color: Colors.white,
                      fontSize: 26,
                      fontWeight: FontWeight.bold)),
              const SizedBox(height: 4),
              const Text(
                'All food donations in real-time.',
                style: TextStyle(color: Colors.white38, fontSize: 13),
              ),
              const SizedBox(height: 8),
              StreamBuilder<QuerySnapshot>(
                stream: _firestoreService.getDonationsByStatus('pickedUp'),
                builder: (context, snapshot) {
                  final rescued = snapshot.data?.docs.length ?? 0;
                  return Text(
                    'Rescued so far: $rescued',
                    style: const TextStyle(
                      color: Color(0xFF22C55E),
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  );
                },
              ),
              const SizedBox(height: 18),

              
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: _filters.entries.map((entry) {
                    final isActive = _activeFilter == entry.key;
                    return Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: InkWell(
                        onTap: () =>
                            setState(() => _activeFilter = entry.key),
                        borderRadius: BorderRadius.circular(20),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 200),
                          padding: const EdgeInsets.symmetric(
                              horizontal: 16, vertical: 8),
                          decoration: BoxDecoration(
                            color: isActive
                                ? const Color(0xFF0D7C66)
                                : const Color(0xFF1A2332),
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(
                              color: isActive
                                  ? const Color(0xFF14B8A6)
                                  : Colors.white.withAlpha(15),
                            ),
                          ),
                          child: Text(
                            entry.value,
                            style: TextStyle(
                              color: isActive ? Colors.white : Colors.white54,
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ),
                    );
                  }).toList(),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),

        
        Expanded(
          child: StreamBuilder<QuerySnapshot>(
            stream: _getStream(),
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Center(
                    child: CircularProgressIndicator(
                        color: Color(0xFF14B8A6)));
              }
              if (snapshot.hasError) {
                return Center(
                    child: Text('Error: ${snapshot.error}',
                        style: const TextStyle(color: Colors.white38)));
              }
              if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                return Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.inbox,
                          color: Colors.white.withAlpha(40), size: 56),
                      const SizedBox(height: 14),
                      const Text('No donations found.',
                          style: TextStyle(
                              color: Colors.white38, fontSize: 14)),
                    ],
                  ),
                );
              }

              final docs = snapshot.data!.docs;

              var allDonations = docs.map((doc) {
                return MapEntry(
                  doc,
                  Donation.fromMap(doc.id, doc.data() as Map<String, dynamic>),
                );
              }).toList();

              // Sort client-side: newest first
              allDonations.sort((a, b) {
                final aTime = a.value.createdAt ?? DateTime(2000);
                final bTime = b.value.createdAt ?? DateTime(2000);
                return bTime.compareTo(aTime);
              });

              
              final filteredDonations = allDonations.where((item) {
                final donation = item.value;
                final name = donation.foodName.toLowerCase();

                
                if (_userPosition != null) {
                  final km = _locationService.calculateDistanceKm(
                    _userPosition!.latitude, _userPosition!.longitude,
                    donation.latitude, donation.longitude,
                  );
                  if (km > _prefDistance) return false; 
                }

                
                if (_prefHalal) {
                  if (name.contains('bacon') || name.contains('pork') || name.contains('lard') || name.contains('non-halal')) {
                    return false; 
                  }
                }

                
                if (_prefVegetarian) {
                  if (name.contains('chicken') || name.contains('beef') || name.contains('meat') || name.contains('fish')) {
                    return false; 
                  }
                }

                return true; 
              }).toList();

              
              if (filteredDonations.isEmpty) {
                return Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.search_off,
                          color: Colors.white.withAlpha(40), size: 56),
                      const SizedBox(height: 14),
                      const Text('No food matches your Preferences.',
                          style: TextStyle(
                              color: Colors.white38, fontSize: 14)),
                    ],
                  ),
                );
              }

              return ListView.builder(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                itemCount: filteredDonations.length, 
                itemBuilder: (context, index) {
                  final doc = filteredDonations[index].key; 
                  final donation = filteredDonations[index].value; 
                  final dist =
                      _formatDist(donation.latitude, donation.longitude);

                  return _DonationCard(
                    key: Key(doc.id),
                    direction: donation.status == DonationStatus.available
                        ? DismissDirection.startToEnd
                        : DismissDirection.none,
                    background: Container(
                      margin: const EdgeInsets.only(bottom: 12),
                      decoration: BoxDecoration(
                        color: const Color(0xFF22C55E),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      alignment: Alignment.centerLeft,
                      padding: const EdgeInsets.only(left: 24),
                      child: const Row(
                        children: [
                          Icon(Icons.check, color: Colors.white),
                          SizedBox(width: 8),
                          Text('Picked Up',
                              style: TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w600)),
                        ],
                      ),
                    ),
                    confirmDismiss: (_) async {
                      return await showDialog<bool>(
                        context: context,
                        builder: (ctx) => AlertDialog(
                          backgroundColor: const Color(0xFF1A2332),
                          title: const Text('Confirm Pickup',
                              style: TextStyle(color: Colors.white)),
                          content: const Text(
                              'Mark this food as picked up?',
                              style: TextStyle(color: Colors.white60)),
                          actions: [
                            TextButton(
                              onPressed: () => Navigator.pop(ctx, false),
                              child: const Text('Cancel',
                                  style:
                                      TextStyle(color: Colors.white54)),
                            ),
                            TextButton(
                              onPressed: () => Navigator.pop(ctx, true),
                              child: const Text('Yes',
                                  style: TextStyle(
                                      color: Color(0xFF22C55E))),
                            ),
                          ],
                        ),
                      );
                    },
                    onDismissed: (_) => _markPickedUp(doc.id),
                    child: Container(
                      margin: const EdgeInsets.only(bottom: 12),
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: const Color(0xFF1A2332),
                        borderRadius: BorderRadius.circular(14),
                        border:
                            Border.all(color: Colors.white.withAlpha(12)),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // Top row — icon, name, status
                          Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.all(8),
                                decoration: BoxDecoration(
                                  color: const Color(0xFF0D7C66)
                                      .withAlpha(30),
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: Icon(
                                    _categoryIcon(donation.category),
                                    color: const Color(0xFF14B8A6),
                                    size: 20),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.start,
                                  children: [
                                    Text(donation.foodName,
                                        style: const TextStyle(
                                            color: Colors.white,
                                            fontSize: 15,
                                            fontWeight: FontWeight.w600)),
                                    const SizedBox(height: 3),
                                    Text(
                                      '${donation.quantity} ${donation.unit} · ${donation.donorName}',
                                      style: const TextStyle(
                                          color: Colors.white38,
                                          fontSize: 12),
                                    ),
                                  ],
                                ),
                              ),
                              // Status badge
                              Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 10, vertical: 4),
                                decoration: BoxDecoration(
                                  color: _statusColor(donation.status)
                                      .withAlpha(20),
                                  borderRadius: BorderRadius.circular(20),
                                ),
                                child: Text(
                                  donation.status.name,
                                  style: TextStyle(
                                      color:
                                          _statusColor(donation.status),
                                      fontSize: 10,
                                      fontWeight: FontWeight.w700),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),

                          // Bottom row — expiry, distance, actions
                          Row(
                            children: [
                              // Expiry
                              Icon(Icons.schedule,
                                  color: _expiryColor(donation.expiryTime),
                                  size: 14),
                              const SizedBox(width: 4),
                              Text(
                                _expiryText(donation.expiryTime),
                                style: TextStyle(
                                    color:
                                        _expiryColor(donation.expiryTime),
                                    fontSize: 11,
                                    fontWeight: FontWeight.w600),
                              ),
                              const SizedBox(width: 16),
                              // Distance
                              if (dist.isNotEmpty) ...[
                                const Icon(Icons.location_on,
                                    color: Colors.white24, size: 14),
                                const SizedBox(width: 2),
                                Text(dist,
                                    style: const TextStyle(
                                        color: Colors.white24,
                                        fontSize: 11)),
                              ],
                              const Spacer(),
                              // Action buttons
                              if (donation.status ==
                                  DonationStatus.available) ...[
                                _ActionChip(
                                  icon: Icons.bookmark_add_outlined,
                                  label: 'Reserve',
                                  color: const Color(0xFFF59E0B),
                                  onTap: () => _markReserved(doc.id),
                                ),
                                const SizedBox(width: 8),
                              ],
                              _ActionChip(
                                icon: Icons.delete_outline,
                                label: 'Delete',
                                color: const Color(0xFFEF4444),
                                onTap: () => _deleteDonation(doc.id),
                              ),
                            ],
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
}

// ─────────────────────────────────────────────────────────────
//  Action Chip Button
// ─────────────────────────────────────────────────────────────
class _ActionChip extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;

  const _ActionChip({
    required this.icon,
    required this.label,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
          color: color.withAlpha(18),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: color.withAlpha(50)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, color: color, size: 13),
            const SizedBox(width: 4),
            Text(label,
                style: TextStyle(
                    color: color,
                    fontSize: 11,
                    fontWeight: FontWeight.w600)),
          ],
        ),
      ),
    );
  }
}
