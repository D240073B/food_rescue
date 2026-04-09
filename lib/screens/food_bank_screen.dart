import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:geolocator/geolocator.dart';
import 'package:food_rescue/models/food_bank.dart';
import 'package:food_rescue/services/firestore_service.dart';
import 'package:food_rescue/services/location_service.dart';

class FoodBankScreen extends StatefulWidget {
  const FoodBankScreen({super.key});

  @override
  State<FoodBankScreen> createState() => _FoodBankScreenState();
}

class _FoodBankScreenState extends State<FoodBankScreen> {
  final FirestoreService _firestoreService = FirestoreService();
  final LocationService _locationService = LocationService();
  Position? _userPosition;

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

  String _formatDist(double lat, double lng) {
    if (_userPosition == null) return '';
    final km = _locationService.calculateDistanceKm(
      _userPosition!.latitude, _userPosition!.longitude, lat, lng,
    );
    if (km < 1) return '${(km * 1000).toInt()} m';
    return '${km.toStringAsFixed(1)} km';
  }

  // ── Add / Edit Dialog ──
  Future<void> _showFoodBankDialog({FoodBank? existing}) async {
    final nameCtrl = TextEditingController(text: existing?.name ?? '');
    final addressCtrl = TextEditingController(text: existing?.address ?? '');
    final descCtrl = TextEditingController(text: existing?.description ?? '');
    final hoursCtrl =
        TextEditingController(text: existing?.operatingHours ?? '');
    final contactCtrl =
        TextEditingController(text: existing?.contactNumber ?? '');

    final allCats = ['cooked', 'raw', 'packaged', 'beverages', 'bakery'];
    List<String> selectedCats =
        List<String>.from(existing?.acceptedCategories ?? []);

    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: const Color(0xFF1A2332),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setDialogState) {
            return Padding(
              padding: EdgeInsets.fromLTRB(
                  24, 24, 24, MediaQuery.of(ctx).viewInsets.bottom + 24),
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Handle bar
                    Center(
                      child: Container(
                        width: 40,
                        height: 4,
                        decoration: BoxDecoration(
                          color: Colors.white24,
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                    ),
                    const SizedBox(height: 20),
                    Text(
                      existing == null
                          ? 'Register Food Bank'
                          : 'Edit Food Bank',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 20),
                    _dialogField(nameCtrl, 'Food Bank Name', Icons.store),
                    const SizedBox(height: 12),
                    _dialogField(addressCtrl, 'Address', Icons.location_on),
                    const SizedBox(height: 12),
                    _dialogField(
                        descCtrl, 'Description (optional)', Icons.info_outline),
                    const SizedBox(height: 12),
                    _dialogField(
                        hoursCtrl, 'Operating Hours (e.g. 9AM–5PM)', Icons.schedule),
                    const SizedBox(height: 12),
                    _dialogField(contactCtrl, 'Contact Number', Icons.phone),
                    const SizedBox(height: 16),
                    const Text('Accepted Categories',
                        style: TextStyle(
                            color: Colors.white70,
                            fontSize: 13,
                            fontWeight: FontWeight.w600)),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: allCats.map((cat) {
                        final sel = selectedCats.contains(cat);
                        return FilterChip(
                          label: Text(cat[0].toUpperCase() + cat.substring(1)),
                          selected: sel,
                          onSelected: (val) {
                            setDialogState(() {
                              if (val) {
                                selectedCats.add(cat);
                              } else {
                                selectedCats.remove(cat);
                              }
                            });
                          },
                          selectedColor: const Color(0xFF0D7C66),
                          backgroundColor: const Color(0xFF0F1419),
                          labelStyle: TextStyle(
                            color: sel ? Colors.white : Colors.white60,
                            fontSize: 12,
                          ),
                          side: BorderSide(
                            color: sel
                                ? const Color(0xFF14B8A6)
                                : Colors.white.withAlpha(20),
                          ),
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(20)),
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 24),
                    SizedBox(
                      width: double.infinity,
                      height: 50,
                      child: ElevatedButton(
                        onPressed: () async {
                          if (nameCtrl.text.trim().isEmpty ||
                              addressCtrl.text.trim().isEmpty) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content:
                                    Text('Name and Address are required'),
                                backgroundColor: Color(0xFFEF4444),
                              ),
                            );
                            return;
                          }

                          if (existing == null) {
                            // Create
                            final fb = FoodBank(
                              name: nameCtrl.text.trim(),
                              address: addressCtrl.text.trim(),
                              description: descCtrl.text.trim(),
                              latitude:
                                  _userPosition?.latitude ?? 0,
                              longitude:
                                  _userPosition?.longitude ?? 0,
                              operatingHours: hoursCtrl.text.trim(),
                              contactNumber: contactCtrl.text.trim(),
                              acceptedCategories: selectedCats,
                            );
                            await _firestoreService.addFoodBank(fb);
                          } else {
                            // Update
                            await _firestoreService
                                .updateFoodBank(existing.id!, {
                              'name': nameCtrl.text.trim(),
                              'address': addressCtrl.text.trim(),
                              'description': descCtrl.text.trim(),
                              'operatingHours': hoursCtrl.text.trim(),
                              'contactNumber': contactCtrl.text.trim(),
                              'acceptedCategories': selectedCats,
                            });
                          }

                          if (ctx.mounted) Navigator.pop(ctx);
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF0D7C66),
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14)),
                          elevation: 0,
                        ),
                        child: Text(
                          existing == null ? 'Register' : 'Save Changes',
                          style: const TextStyle(
                              fontSize: 15, fontWeight: FontWeight.w600),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  Widget _dialogField(
      TextEditingController ctrl, String hint, IconData icon) {
    return TextFormField(
      controller: ctrl,
      style: const TextStyle(color: Colors.white, fontSize: 14),
      decoration: InputDecoration(
        prefixIcon: Icon(icon, color: const Color(0xFF14B8A6), size: 20),
        hintText: hint,
        hintStyle: const TextStyle(color: Colors.white30, fontSize: 14),
        filled: true,
        fillColor: const Color(0xFF0F1419),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide.none,
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: Color(0xFF14B8A6)),
        ),
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      ),
    );
  }

  Future<void> _confirmDelete(String id) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFF1A2332),
        title: const Text('Delete Food Bank',
            style: TextStyle(color: Colors.white)),
        content: const Text('Are you sure you want to remove this food bank?',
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
      await _firestoreService.deleteFoodBank(id);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ── Header ──
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 56, 20, 0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Food Banks',
                      style: TextStyle(
                          color: Colors.white,
                          fontSize: 26,
                          fontWeight: FontWeight.bold)),
                  const SizedBox(height: 4),
                  const Text(
                    'Community food banks near you.',
                    style: TextStyle(color: Colors.white38, fontSize: 13),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),

            // ── List ──
            Expanded(
              child: StreamBuilder<QuerySnapshot>(
                stream: _firestoreService.getFoodBanks(),
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const Center(
                        child: CircularProgressIndicator(
                            color: Color(0xFF14B8A6)));
                  }
                  if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                    return Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.store,
                              color: Colors.white.withAlpha(40), size: 56),
                          const SizedBox(height: 14),
                          const Text('No food banks registered yet.',
                              style: TextStyle(
                                  color: Colors.white38, fontSize: 14)),
                          const SizedBox(height: 8),
                          const Text('Tap + to register one!',
                              style: TextStyle(
                                  color: Colors.white24, fontSize: 12)),
                        ],
                      ),
                    );
                  }

                  final docs = snapshot.data!.docs;
                  return ListView.builder(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    itemCount: docs.length,
                    itemBuilder: (context, index) {
                      final doc = docs[index];
                      final fb = FoodBank.fromMap(
                          doc.id, doc.data() as Map<String, dynamic>);
                      final dist = _formatDist(fb.latitude, fb.longitude);

                      return Container(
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
                            Row(
                              children: [
                                Container(
                                  padding: const EdgeInsets.all(8),
                                  decoration: BoxDecoration(
                                    color:
                                        const Color(0xFFF59E0B).withAlpha(25),
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                  child: const Icon(Icons.store,
                                      color: Color(0xFFF59E0B), size: 20),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(fb.name,
                                          style: const TextStyle(
                                              color: Colors.white,
                                              fontSize: 15,
                                              fontWeight: FontWeight.w600)),
                                      if (fb.address.isNotEmpty)
                                        Text(fb.address,
                                            style: const TextStyle(
                                                color: Colors.white38,
                                                fontSize: 12),
                                            maxLines: 1,
                                            overflow:
                                                TextOverflow.ellipsis),
                                    ],
                                  ),
                                ),
                                if (dist.isNotEmpty)
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 8, vertical: 4),
                                    decoration: BoxDecoration(
                                      color: const Color(0xFFF59E0B)
                                          .withAlpha(15),
                                      borderRadius:
                                          BorderRadius.circular(16),
                                    ),
                                    child: Text(dist,
                                        style: const TextStyle(
                                            color: Color(0xFFF59E0B),
                                            fontSize: 11,
                                            fontWeight: FontWeight.w700)),
                                  ),
                              ],
                            ),
                            if (fb.operatingHours.isNotEmpty ||
                                fb.contactNumber.isNotEmpty) ...[
                              const SizedBox(height: 12),
                              Row(
                                children: [
                                  if (fb.operatingHours.isNotEmpty) ...[
                                    const Icon(Icons.schedule,
                                        color: Colors.white30, size: 14),
                                    const SizedBox(width: 4),
                                    Text(fb.operatingHours,
                                        style: const TextStyle(
                                            color: Colors.white30,
                                            fontSize: 11)),
                                    const SizedBox(width: 16),
                                  ],
                                  if (fb.contactNumber.isNotEmpty) ...[
                                    const Icon(Icons.phone,
                                        color: Colors.white30, size: 14),
                                    const SizedBox(width: 4),
                                    Text(fb.contactNumber,
                                        style: const TextStyle(
                                            color: Colors.white30,
                                            fontSize: 11)),
                                  ],
                                ],
                              ),
                            ],
                            if (fb.acceptedCategories.isNotEmpty) ...[
                              const SizedBox(height: 10),
                              Wrap(
                                spacing: 6,
                                runSpacing: 4,
                                children:
                                    fb.acceptedCategories.map((cat) {
                                  return Container(
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 8, vertical: 3),
                                    decoration: BoxDecoration(
                                      color: const Color(0xFF14B8A6)
                                          .withAlpha(15),
                                      borderRadius:
                                          BorderRadius.circular(12),
                                    ),
                                    child: Text(cat,
                                        style: const TextStyle(
                                            color: Color(0xFF14B8A6),
                                            fontSize: 10)),
                                  );
                                }).toList(),
                              ),
                            ],
                            const SizedBox(height: 10),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.end,
                              children: [
                                IconButton(
                                  onPressed: () =>
                                      _showFoodBankDialog(existing: fb),
                                  icon: const Icon(Icons.edit,
                                      color: Color(0xFF14B8A6), size: 18),
                                  padding: EdgeInsets.zero,
                                  constraints: const BoxConstraints(),
                                ),
                                const SizedBox(width: 16),
                                IconButton(
                                  onPressed: () =>
                                      _confirmDelete(fb.id!),
                                  icon: const Icon(Icons.delete_outline,
                                      color: Color(0xFFEF4444), size: 18),
                                  padding: EdgeInsets.zero,
                                  constraints: const BoxConstraints(),
                                ),
                              ],
                            ),
                          ],
                        ),
                      );
                    },
                  );
                },
              ),
            ),
          ],
        ),

        // ── FAB ──
        Positioned(
          bottom: 20,
          right: 20,
          child: FloatingActionButton(
            onPressed: () => _showFoodBankDialog(),
            backgroundColor: const Color(0xFF0D7C66),
            child: const Icon(Icons.add, color: Colors.white),
          ),
        ),
      ],
    );
  }
}
