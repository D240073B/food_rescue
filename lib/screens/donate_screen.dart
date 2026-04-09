import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:food_rescue/models/donation.dart';
import 'package:food_rescue/services/location_service.dart';
import 'package:food_rescue/services/firestore_service.dart';

class DonateScreen extends StatefulWidget {
  const DonateScreen({super.key});

  @override
  State<DonateScreen> createState() => _DonateScreenState();
}

class _DonateScreenState extends State<DonateScreen> {
  final _formKey = GlobalKey<FormState>();
  final TextEditingController _foodNameCtrl = TextEditingController();
  final TextEditingController _descCtrl = TextEditingController();
  final TextEditingController _quantityCtrl = TextEditingController();
  final TextEditingController _donorNameCtrl = TextEditingController();

  FoodCategory _selectedCategory = FoodCategory.cooked;
  DonorType _selectedDonorType = DonorType.individual;
  String _selectedUnit = 'pcs';
  DateTime? _expiryTime;

  String _currentAddress = 'Fetching location...';
  Position? _currentPosition;
  bool _isSubmitting = false;

  @override
  void initState() {
    super.initState();
    _getLocation();
  }

  @override
  void dispose() {
    _foodNameCtrl.dispose();
    _descCtrl.dispose();
    _quantityCtrl.dispose();
    _donorNameCtrl.dispose();
    super.dispose();
  }

  Future<void> _getLocation() async {
    try {
      final locationService = LocationService();
      final position = await locationService.getCurrentLocation();
      final address =
          await locationService.getAddressFromCoordinates(position);
      if (!mounted) return;
      setState(() {
        _currentPosition = position;
        _currentAddress = address;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _currentAddress = 'Unable to get location');
    }
  }

  Future<void> _pickExpiry() async {
    final date = await showDatePicker(
      context: context,
      initialDate: DateTime.now().add(const Duration(hours: 6)),
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 30)),
      builder: (context, child) => Theme(
        data: Theme.of(context).copyWith(
          colorScheme: const ColorScheme.dark(
            primary: Color(0xFF14B8A6),
            surface: Color(0xFF1A2332),
          ),
        ),
        child: child!,
      ),
    );
    if (date == null || !mounted) return;

    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.now(),
      builder: (context, child) => Theme(
        data: Theme.of(context).copyWith(
          colorScheme: const ColorScheme.dark(
            primary: Color(0xFF14B8A6),
            surface: Color(0xFF1A2332),
          ),
        ),
        child: child!,
      ),
    );
    if (time == null || !mounted) return;

    setState(() {
      _expiryTime = DateTime(date.year, date.month, date.day, time.hour, time.minute);
    });
  }

  Future<void> _submitDonation() async {
    if (!_formKey.currentState!.validate()) return;
    if (_currentPosition == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Still fetching location, please wait...'),
          backgroundColor: Color(0xFFF59E0B),
        ),
      );
      return;
    }

    setState(() => _isSubmitting = true);

    try {
      final donation = Donation(
        foodName: _foodNameCtrl.text.trim(),
        description: _descCtrl.text.trim(),
        category: _selectedCategory,
        quantity: int.parse(_quantityCtrl.text),
        unit: _selectedUnit,
        donorName: _donorNameCtrl.text.trim(),
        donorType: _selectedDonorType,
        expiryTime: _expiryTime,
        latitude: _currentPosition!.latitude,
        longitude: _currentPosition!.longitude,
        address: _currentAddress,
      );

      await FirestoreService().addDonation(donation);

      _foodNameCtrl.clear();
      _descCtrl.clear();
      _quantityCtrl.clear();
      _donorNameCtrl.clear();
      setState(() {
        _expiryTime = null;
        _isSubmitting = false;
      });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('🎉 Donation submitted successfully!'),
            backgroundColor: Color(0xFF22C55E),
          ),
        );
      }
    } catch (e) {
      setState(() => _isSubmitting = false);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error: $e'),
            backgroundColor: const Color(0xFFEF4444),
          ),
        );
      }
    }
  }

  // ── Build Helpers ──

  Widget _buildTextField({
    required TextEditingController controller,
    required String hint,
    required IconData icon,
    TextInputType keyboardType = TextInputType.text,
    int maxLines = 1,
    String? Function(String?)? validator,
  }) {
    return TextFormField(
      controller: controller,
      keyboardType: keyboardType,
      maxLines: maxLines,
      style: const TextStyle(color: Colors.white, fontSize: 14),
      validator: validator,
      decoration: InputDecoration(
        prefixIcon: Icon(icon, color: const Color(0xFF14B8A6), size: 20),
        hintText: hint,
        hintStyle: const TextStyle(color: Colors.white30, fontSize: 14),
        filled: true,
        fillColor: const Color(0xFF1A2332),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: Colors.white.withAlpha(20)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: Color(0xFF14B8A6)),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: Color(0xFFEF4444)),
        ),
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      ),
    );
  }

  Widget _buildSectionLabel(String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10, top: 6),
      child: Text(
        text,
        style: const TextStyle(
          color: Colors.white70,
          fontSize: 13,
          fontWeight: FontWeight.w600,
          letterSpacing: 0.5,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Form(
      key: _formKey,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 56, 20, 32),
        children: [
          // ── Header ──
          const Text(
            'Donate Food',
            style: TextStyle(
              color: Colors.white,
              fontSize: 26,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 4),
          const Text(
            'Help redirect surplus food to those in need.',
            style: TextStyle(color: Colors.white38, fontSize: 13),
          ),
          const SizedBox(height: 24),

          // ── Food Details ──
          _buildSectionLabel('FOOD DETAILS'),
          _buildTextField(
            controller: _foodNameCtrl,
            hint: 'Food Name',
            icon: Icons.restaurant,
            validator: (v) => v == null || v.trim().isEmpty ? 'Required' : null,
          ),
          const SizedBox(height: 12),
          _buildTextField(
            controller: _descCtrl,
            hint: 'Description (optional)',
            icon: Icons.description,
            maxLines: 2,
          ),
          const SizedBox(height: 12),

          // Quantity + Unit row
          Row(
            children: [
              Expanded(
                flex: 2,
                child: _buildTextField(
                  controller: _quantityCtrl,
                  hint: 'Quantity',
                  icon: Icons.tag,
                  keyboardType: TextInputType.number,
                  validator: (v) {
                    if (v == null || v.trim().isEmpty) return 'Required';
                    if (int.tryParse(v) == null) return 'Number only';
                    return null;
                  },
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  decoration: BoxDecoration(
                    color: const Color(0xFF1A2332),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: Colors.white.withAlpha(20)),
                  ),
                  child: DropdownButtonHideUnderline(
                    child: DropdownButton<String>(
                      value: _selectedUnit,
                      dropdownColor: const Color(0xFF1A2332),
                      style: const TextStyle(color: Colors.white, fontSize: 14),
                      isExpanded: true,
                      items: ['pcs', 'kg', 'boxes', 'bags']
                          .map((u) => DropdownMenuItem(value: u, child: Text(u)))
                          .toList(),
                      onChanged: (v) => setState(() => _selectedUnit = v!),
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),

          // ── Category Chips ──
          _buildSectionLabel('CATEGORY'),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: FoodCategory.values.map((cat) {
              final isSelected = cat == _selectedCategory;
              final icons = {
                FoodCategory.cooked: Icons.restaurant,
                FoodCategory.raw: Icons.grass,
                FoodCategory.packaged: Icons.inventory_2,
                FoodCategory.beverages: Icons.local_drink,
                FoodCategory.bakery: Icons.bakery_dining,
              };
              return FilterChip(
                label: Text(cat.name[0].toUpperCase() + cat.name.substring(1)),
                avatar: Icon(icons[cat], size: 16,
                    color: isSelected ? Colors.white : const Color(0xFF14B8A6)),
                selected: isSelected,
                onSelected: (_) => setState(() => _selectedCategory = cat),
                selectedColor: const Color(0xFF0D7C66),
                backgroundColor: const Color(0xFF1A2332),
                labelStyle: TextStyle(
                  color: isSelected ? Colors.white : Colors.white60,
                  fontSize: 12,
                ),
                side: BorderSide(
                  color: isSelected
                      ? const Color(0xFF14B8A6)
                      : Colors.white.withAlpha(20),
                ),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(20)),
              );
            }).toList(),
          ),
          const SizedBox(height: 20),

          // ── Donor Info ──
          _buildSectionLabel('DONOR INFORMATION'),
          _buildTextField(
            controller: _donorNameCtrl,
            hint: 'Your Name / Organization',
            icon: Icons.person,
            validator: (v) => v == null || v.trim().isEmpty ? 'Required' : null,
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            decoration: BoxDecoration(
              color: const Color(0xFF1A2332),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.white.withAlpha(20)),
            ),
            child: DropdownButtonHideUnderline(
              child: DropdownButton<DonorType>(
                value: _selectedDonorType,
                dropdownColor: const Color(0xFF1A2332),
                style: const TextStyle(color: Colors.white, fontSize: 14),
                isExpanded: true,
                items: DonorType.values.map((t) {
                  final labels = {
                    DonorType.individual: '👤  Individual',
                    DonorType.restaurant: '🍽️  Restaurant',
                    DonorType.canteen: '🏫  Canteen',
                    DonorType.market: '🏪  Market',
                  };
                  return DropdownMenuItem(
                      value: t, child: Text(labels[t]!));
                }).toList(),
                onChanged: (v) => setState(() => _selectedDonorType = v!),
              ),
            ),
          ),
          const SizedBox(height: 20),

          // ── Expiry ──
          _buildSectionLabel('EXPIRY TIME'),
          InkWell(
            onTap: _pickExpiry,
            borderRadius: BorderRadius.circular(12),
            child: Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: const Color(0xFF1A2332),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.white.withAlpha(20)),
              ),
              child: Row(
                children: [
                  const Icon(Icons.schedule, color: Color(0xFF14B8A6), size: 20),
                  const SizedBox(width: 12),
                  Text(
                    _expiryTime != null
                        ? '${_expiryTime!.day}/${_expiryTime!.month}/${_expiryTime!.year}  ${_expiryTime!.hour.toString().padLeft(2, '0')}:${_expiryTime!.minute.toString().padLeft(2, '0')}'
                        : 'Set expiry time (optional)',
                    style: TextStyle(
                      color: _expiryTime != null ? Colors.white : Colors.white30,
                      fontSize: 14,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 20),

          // ── Location ──
          _buildSectionLabel('PICKUP LOCATION'),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: const Color(0xFF1A2332),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.white.withAlpha(20)),
            ),
            child: Row(
              children: [
                const Icon(Icons.location_on, color: Color(0xFFF59E0B), size: 20),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    _currentAddress,
                    style: const TextStyle(color: Colors.white70, fontSize: 13),
                  ),
                ),
                IconButton(
                  onPressed: _getLocation,
                  icon: const Icon(Icons.refresh, color: Color(0xFF14B8A6), size: 18),
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(),
                ),
              ],
            ),
          ),
          const SizedBox(height: 32),

          // ── Submit Button ──
          SizedBox(
            width: double.infinity,
            height: 52,
            child: ElevatedButton(
              onPressed: _isSubmitting ? null : _submitDonation,
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF0D7C66),
                foregroundColor: Colors.white,
                disabledBackgroundColor: const Color(0xFF0D7C66).withAlpha(100),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
                elevation: 0,
              ),
              child: _isSubmitting
                  ? const SizedBox(
                      width: 22,
                      height: 22,
                      child: CircularProgressIndicator(
                          color: Colors.white, strokeWidth: 2.5),
                    )
                  : const Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.volunteer_activism, size: 20),
                        SizedBox(width: 10),
                        Text('Donate Food',
                            style: TextStyle(
                                fontSize: 16, fontWeight: FontWeight.w600)),
                      ],
                    ),
            ),
          ),
        ],
      ),
    );
  }
}
