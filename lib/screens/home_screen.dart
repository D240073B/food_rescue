import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:food_rescue/models/food.dart';
import 'package:food_rescue/services/location_service.dart';
import 'package:food_rescue/services/firestore_service.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  // Text editing controllers
  final TextEditingController _foodNameController = TextEditingController();
  final TextEditingController _quantityController = TextEditingController();

  // Location state
  String _currentAddress = 'Fetching location...';
  Position? _currentPosition;

  @override
  void initState() {
    super.initState();
    _getLocation();
  }

  @override
  void dispose() {
    _foodNameController.dispose();
    _quantityController.dispose();
    super.dispose();
  }

  // Get current location using LocationService
  Future<void> _getLocation() async {
    try {
      // Create location service object
      final locationService = LocationService();
      // Get current location
      final position = await locationService.getCurrentLocation();
      // Get current address
      final address = await locationService.getAddressFromCoordinates(position);
      // Set state to update location/address
      if (!mounted) return;
      setState(() {
        _currentPosition = position;
        _currentAddress = address;
      });
    } catch (e) {
      // Print error for debugging
      print(e);
      if (!mounted) return;
      setState(() {
        _currentAddress = 'Unable to get location';
      });
    }
  }

  // Submit donation method
  Future<void> _submitDonation() async {
    // Validate inputs before submitting
    if (_foodNameController.text.isEmpty || _quantityController.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please fill in all fields'),
          backgroundColor: Colors.orange,
        ),
      );
      return;
    }

    try {
      // Create food object
      final food = Food(
        name: _foodNameController.text,
        quantity: int.parse(_quantityController.text),
        location: _currentPosition!,
      );
      // Call firestore service to add food donation
      final firestoreService = FirestoreService();
      await firestoreService.addDonation(food);
      // Clear text controller
      _foodNameController.clear();
      _quantityController.clear();
      // Show success SnackBar
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Submitted successfully!'),
            backgroundColor: Colors.green,
          ),
        );
      }
    } catch (e) {
      // Show error SnackBar
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(16.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Food Name TextField
          TextField(
            controller: _foodNameController,
            decoration: InputDecoration(
              prefixIcon: const Icon(Icons.restaurant, color: Colors.red),
              hintText: 'Food Name',
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(8.0),
              ),
            ),
          ),
          const SizedBox(height: 16),

          // Quantity TextField
          TextField(
            controller: _quantityController,
            decoration: InputDecoration(
              prefixIcon: const Icon(Icons.tag, color: Colors.red),
              hintText: 'Quantity',
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(8.0),
              ),
            ),
            keyboardType: TextInputType.number,
          ),
          const SizedBox(height: 16),

          // Location Row (dynamic from LocationService)
          Row(
            children: [
              const Icon(Icons.location_on, color: Colors.red),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  _currentAddress,
                  style: const TextStyle(fontSize: 14),
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),

          // Donate Food Button
          SizedBox(
            width: double.infinity,
            child: MaterialButton(
              onPressed: _submitDonation,
              color: Colors.red,
              textColor: Colors.white,
              padding: const EdgeInsets.symmetric(vertical: 14),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8.0),
              ),
              child: const Text(
                'Donate Food',
                style: TextStyle(fontSize: 16),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
