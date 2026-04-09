import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:food_rescue/models/food.dart';

class FirestoreService {
  final CollectionReference _donationsCollection =
      FirebaseFirestore.instance.collection('donations');

  // Add a food donation to Firestore
  Future<void> addDonation(Food food) async {
    await _donationsCollection.add({
      'name': food.name,
      'quantity': food.quantity,
      'latitude': food.location.latitude,
      'longitude': food.location.longitude,
      'createdAt': FieldValue.serverTimestamp(),
    });
  }

  // Get a stream of all donations (real-time updates)
  Stream<QuerySnapshot> getDonations() {
    return _donationsCollection.orderBy('createdAt', descending: true).snapshots();
  }

  // Delete a food donation from Firestore
  Future<void> deleteDonation(String docId) async {
    await _donationsCollection.doc(docId).delete();
  }
}
