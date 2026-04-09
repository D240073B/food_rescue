import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:geolocator/geolocator.dart';
import 'package:food_rescue/models/donation.dart';
import 'package:food_rescue/models/food_bank.dart';
import 'package:food_rescue/services/firestore_service.dart';
import 'package:food_rescue/services/location_service.dart';

class NearbyScreen extends StatefulWidget {
  const NearbyScreen({super.key});

  @override
  State<NearbyScreen> createState() => _NearbyScreenState();
}

class _NearbyScreenState extends State<NearbyScreen> {
  final FirestoreService _firestoreService = FirestoreService();
  final LocationService _locationService = LocationService();

  Position? _userPosition;
  bool _showDonations = true; // toggle between donations / food banks

  @override
  void initState() {
    super.initState();
    _fetchLocation();
  }

  Future<void> _fetchLocation() async {
    try {
      final pos = await _locationService.getCurrentLocation();
      if (!mounted) return;
      setState(() => _userPosition = pos);
    } catch (_) {}
  }

  double _distanceTo(double lat, double lng) {
    if (_userPosition == null) return 0;
    return _locationService.calculateDistanceKm(
      _userPosition!.latitude,
      _userPosition!.longitude,
      lat,
      lng,
    );
  }

  String _formatDist(double km) {
    if (km < 1) return '${(km * 1000).toInt()} m';
    return '${km.toStringAsFixed(1)} km';
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        // ── Header + Toggle ──
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 56, 20, 0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Nearby',
                style: TextStyle(
                    color: Colors.white,
                    fontSize: 26,
                    fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 4),
              Text(
                _userPosition != null
                    ? 'Sorted by distance from you'
                    : 'Fetching your location...',
                style: const TextStyle(color: Colors.white38, fontSize: 13),
              ),
              const SizedBox(height: 18),
              // Toggle row
              Row(
                children: [
                  _ToggleButton(
                    label: 'Donations',
                    icon: Icons.volunteer_activism,
                    isActive: _showDonations,
                    onTap: () => setState(() => _showDonations = true),
                  ),
                  const SizedBox(width: 10),
                  _ToggleButton(
                    label: 'Food Banks',
                    icon: Icons.store,
                    isActive: !_showDonations,
                    onTap: () => setState(() => _showDonations = false),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),

        // ── List ──
        Expanded(
          child: RefreshIndicator(
            color: const Color(0xFF14B8A6),
            onRefresh: _fetchLocation,
            child: _showDonations ? _buildDonationsList() : _buildFoodBanksList(),
          ),
        ),
      ],
    );
  }

  Widget _buildDonationsList() {
    return StreamBuilder<QuerySnapshot>(
      stream: _firestoreService.getDonationsByStatus('available'),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(
              child: CircularProgressIndicator(color: Color(0xFF14B8A6)));
        }
        if (snapshot.hasError) {
          return _emptyState('Error loading donations');
        }
        if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
          return _emptyState('No available donations nearby');
        }

        final items = snapshot.data!.docs.map((doc) {
          final data = doc.data() as Map<String, dynamic>;
          return Donation.fromMap(doc.id, data);
        }).toList();

        // Sort by distance
        if (_userPosition != null) {
          items.sort((a, b) {
            final dA = _distanceTo(a.latitude, a.longitude);
            final dB = _distanceTo(b.latitude, b.longitude);
            return dA.compareTo(dB);
          });
        }

        return ListView.builder(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          itemCount: items.length,
          itemBuilder: (context, index) {
            final d = items[index];
            final dist = _distanceTo(d.latitude, d.longitude);
            return _NearbyDonationCard(donation: d, distance: _formatDist(dist));
          },
        );
      },
    );
  }

  Widget _buildFoodBanksList() {
    return StreamBuilder<QuerySnapshot>(
      stream: _firestoreService.getFoodBanks(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(
              child: CircularProgressIndicator(color: Color(0xFF14B8A6)));
        }
        if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
          return _emptyState('No food banks registered yet');
        }

        final items = snapshot.data!.docs.map((doc) {
          final data = doc.data() as Map<String, dynamic>;
          return FoodBank.fromMap(doc.id, data);
        }).toList();

        if (_userPosition != null) {
          items.sort((a, b) {
            final dA = _distanceTo(a.latitude, a.longitude);
            final dB = _distanceTo(b.latitude, b.longitude);
            return dA.compareTo(dB);
          });
        }

        return ListView.builder(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          itemCount: items.length,
          itemBuilder: (context, index) {
            final fb = items[index];
            final dist = _distanceTo(fb.latitude, fb.longitude);
            return _NearbyFoodBankCard(foodBank: fb, distance: _formatDist(dist));
          },
        );
      },
    );
  }

  Widget _emptyState(String msg) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.explore_off, color: Colors.white.withAlpha(40), size: 56),
          const SizedBox(height: 14),
          Text(msg, style: const TextStyle(color: Colors.white38, fontSize: 14)),
        ],
      ),
    );
  }
}

// ── Toggle Button ──
class _ToggleButton extends StatelessWidget {
  final String label;
  final IconData icon;
  final bool isActive;
  final VoidCallback onTap;

  const _ToggleButton({
    required this.label,
    required this.icon,
    required this.isActive,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: const EdgeInsets.symmetric(vertical: 12),
          decoration: BoxDecoration(
            color: isActive ? const Color(0xFF0D7C66) : const Color(0xFF1A2332),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: isActive
                  ? const Color(0xFF14B8A6)
                  : Colors.white.withAlpha(15),
            ),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon,
                  color: isActive ? Colors.white : Colors.white54, size: 18),
              const SizedBox(width: 8),
              Text(
                label,
                style: TextStyle(
                  color: isActive ? Colors.white : Colors.white54,
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ── Nearby Donation Card ──
class _NearbyDonationCard extends StatelessWidget {
  final Donation donation;
  final String distance;

  const _NearbyDonationCard({required this.donation, required this.distance});

  IconData _catIcon() {
    switch (donation.category) {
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

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFF1A2332),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.white.withAlpha(12)),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: const Color(0xFF0D7C66).withAlpha(30),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(_catIcon(), color: const Color(0xFF14B8A6), size: 22),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(donation.foodName,
                    style: const TextStyle(
                        color: Colors.white,
                        fontSize: 15,
                        fontWeight: FontWeight.w600)),
                const SizedBox(height: 4),
                Text(
                  '${donation.quantity} ${donation.unit} · ${donation.category.name}',
                  style: const TextStyle(color: Colors.white38, fontSize: 12),
                ),
                if (donation.address.isNotEmpty) ...[
                  const SizedBox(height: 3),
                  Text(
                    donation.address,
                    style: const TextStyle(color: Colors.white24, fontSize: 11),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              color: const Color(0xFF14B8A6).withAlpha(20),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(
              distance,
              style: const TextStyle(
                  color: Color(0xFF14B8A6),
                  fontSize: 12,
                  fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );
  }
}

// ── Nearby Food Bank Card ──
class _NearbyFoodBankCard extends StatelessWidget {
  final FoodBank foodBank;
  final String distance;

  const _NearbyFoodBankCard({required this.foodBank, required this.distance});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFF1A2332),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.white.withAlpha(12)),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: const Color(0xFFF59E0B).withAlpha(25),
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Icon(Icons.store, color: Color(0xFFF59E0B), size: 22),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(foodBank.name,
                    style: const TextStyle(
                        color: Colors.white,
                        fontSize: 15,
                        fontWeight: FontWeight.w600)),
                const SizedBox(height: 4),
                Text(
                  foodBank.address,
                  style: const TextStyle(color: Colors.white38, fontSize: 12),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                if (foodBank.operatingHours.isNotEmpty) ...[
                  const SizedBox(height: 3),
                  Text(
                    '🕐 ${foodBank.operatingHours}',
                    style: const TextStyle(color: Colors.white24, fontSize: 11),
                  ),
                ],
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              color: const Color(0xFFF59E0B).withAlpha(20),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(
              distance,
              style: const TextStyle(
                  color: Color(0xFFF59E0B),
                  fontSize: 12,
                  fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );
  }
}
