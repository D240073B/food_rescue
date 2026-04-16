import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:geolocator/geolocator.dart';
import 'package:food_rescue/models/donation.dart';
import 'package:food_rescue/models/food_bank.dart';
import 'package:food_rescue/services/firestore_service.dart';
import 'package:food_rescue/services/location_service.dart';
import 'package:food_rescue/services/ai_service.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen>
    with SingleTickerProviderStateMixin {
  final FirestoreService _firestoreService = FirestoreService();
  final LocationService _locationService = LocationService();
  final AiService _aiService = AiService();

  int _foodBankCount = 0;
  List<String> _recommendations = [];
  Position? _userPosition;

  late AnimationController _animController;
  late Animation<double> _fadeAnim;

  @override
  void initState() {
    super.initState();
    _animController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 800),
    );
    _fadeAnim = CurvedAnimation(parent: _animController, curve: Curves.easeOut);
    _loadData();
  }

  @override
  void dispose() {
    _animController.dispose();
    super.dispose();
  }

  Future<void> _loadData() async {
    try {
      _userPosition = await _locationService.getCurrentLocation();
    } catch (_) {}

    final bankCount = await _firestoreService.getFoodBankCount();

    // Load recommendations
    List<String> recs = [];
    try {
      final donSnap = await FirebaseFirestore.instance
          .collection('donations')
          .where('status', isEqualTo: 'available')
          .get();
      final bankSnap =
          await FirebaseFirestore.instance.collection('food_banks').get();

      final donations = donSnap.docs
          .map((d) => Donation.fromMap(d.id, d.data()))
          .toList();
      final banks = bankSnap.docs
          .map((d) => FoodBank.fromMap(d.id, d.data()))
          .toList();

      recs = _aiService.getSmartRecommendations(
        donations: donations,
        foodBanks: banks,
        userLat: _userPosition?.latitude ?? 0,
        userLng: _userPosition?.longitude ?? 0,
      );
    } catch (_) {
      recs = ['🌱 Start by adding a donation or registering a local food bank!'];
    }

    if (!mounted) return;
    setState(() {
      _foodBankCount = bankCount;
      _recommendations = recs;
    });
    _animController.forward();
  }

  String _greeting() {
    final hour = DateTime.now().hour;
    if (hour < 12) return 'Good Morning';
    if (hour < 17) return 'Good Afternoon';
    return 'Good Evening';
  }

  @override
  Widget build(BuildContext context) {
    return FadeTransition(
      opacity: _fadeAnim,
      child: RefreshIndicator(
        color: const Color(0xFF14B8A6),
        onRefresh: _loadData,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 56, 20, 24),
          children: [
            // ── Greeting Header ──
            Text(
              _greeting(),
              style: const TextStyle(
                color: Colors.white70,
                fontSize: 16,
              ),
            ),
            const SizedBox(height: 4),
            const Text(
              'Zero Hunger',
              style: TextStyle(
                color: Colors.white,
                fontSize: 28,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 4),
            const Text(
              'Rescue food. Feed communities.',
              style: TextStyle(color: Colors.white38, fontSize: 14),
            ),
            const SizedBox(height: 28),

            // ── Stats Cards ──
            Row(
              children: [
                StreamBuilder<QuerySnapshot>(
                  stream: _firestoreService.getDonationsByStatus('available'),
                  builder: (context, snapshot) {
                    final activeCount = snapshot.data?.docs.length ?? 0;
                    return _StatCard(
                      icon: Icons.volunteer_activism,
                      label: 'Active',
                      value: '$activeCount',
                      color: const Color(0xFF14B8A6),
                    );
                  },
                ),
                const SizedBox(width: 12),
                _StatCard(
                  icon: Icons.store,
                  label: 'Food Banks',
                  value: '$_foodBankCount',
                  color: const Color(0xFFF59E0B),
                ),
                const SizedBox(width: 12),
                StreamBuilder<QuerySnapshot>(
                  stream: _firestoreService.getDonationsByStatus('pickedUp'),
                  builder: (context, snapshot) {
                    final rescuedCount = snapshot.data?.docs.length ?? 0;
                    return _StatCard(
                      icon: Icons.check_circle,
                      label: 'Rescued',
                      value: '$rescuedCount',
                      color: const Color(0xFF22C55E),
                    );
                  },
                ),
              ],
            ),
            const SizedBox(height: 28),

            // ── AI Insights Card ──
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFF1A2332), Color(0xFF0D2137)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: const Color(0xFF14B8A6).withAlpha(60)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(6),
                        decoration: BoxDecoration(
                          color: const Color(0xFF14B8A6).withAlpha(40),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: const Icon(Icons.auto_awesome,
                            color: Color(0xFF14B8A6), size: 18),
                      ),
                      const SizedBox(width: 10),
                      const Text(
                        'AI Insights',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  ..._recommendations.map(
                    (r) => Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Text(
                        r,
                        style: const TextStyle(
                            color: Colors.white70, fontSize: 13, height: 1.4),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 28),

            // ── Recent Activity ──
            const Text(
              'Recent Activity',
              style: TextStyle(
                color: Colors.white,
                fontSize: 18,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 14),
            StreamBuilder<QuerySnapshot>(
              stream: _firestoreService.getDonations(),
              builder: (context, snapshot) {
                if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                  return Container(
                    padding: const EdgeInsets.all(24),
                    decoration: BoxDecoration(
                      color: const Color(0xFF1A2332),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Center(
                      child: Text(
                        'No donations yet.\nStart rescuing food!',
                        textAlign: TextAlign.center,
                        style: TextStyle(color: Colors.white38, fontSize: 14),
                      ),
                    ),
                  );
                }

                final docs = snapshot.data!.docs.take(5).toList();
                return Column(
                  children: docs.map((doc) {
                    final data = doc.data() as Map<String, dynamic>;
                    final donation = Donation.fromMap(doc.id, data);
                    return _RecentActivityTile(donation: donation);
                  }).toList(),
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}

// ── Stats Card Widget ──
class _StatCard extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final Color color;

  const _StatCard({
    required this.icon,
    required this.label,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 18, horizontal: 12),
        decoration: BoxDecoration(
          color: const Color(0xFF1A2332),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: color.withAlpha(50)),
        ),
        child: Column(
          children: [
            Icon(icon, color: color, size: 26),
            const SizedBox(height: 8),
            Text(
              value,
              style: TextStyle(
                color: color,
                fontSize: 24,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              label,
              style: const TextStyle(color: Colors.white54, fontSize: 11),
            ),
          ],
        ),
      ),
    );
  }
}

// ── Recent Activity Tile ──
class _RecentActivityTile extends StatelessWidget {
  final Donation donation;
  const _RecentActivityTile({required this.donation});

  IconData _categoryIcon() {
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

  Color _statusColor() {
    switch (donation.status) {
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

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFF1A2332),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.white.withAlpha(15)),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: const Color(0xFF0D7C66).withAlpha(30),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(_categoryIcon(), color: const Color(0xFF14B8A6), size: 20),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  donation.foodName,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  '${donation.quantity} ${donation.unit} · ${donation.donorName}',
                  style: const TextStyle(color: Colors.white38, fontSize: 12),
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: _statusColor().withAlpha(25),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(
              donation.status.name,
              style: TextStyle(color: _statusColor(), fontSize: 11, fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
    );
  }
}
