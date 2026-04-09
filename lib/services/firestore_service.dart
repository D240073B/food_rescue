import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:food_rescue/models/donation.dart';
import 'package:food_rescue/models/food_bank.dart';

class FirestoreService {
  // ─── Collections ───
  final CollectionReference _donationsCollection =
      FirebaseFirestore.instance.collection('donations');

  final CollectionReference _foodBanksCollection =
      FirebaseFirestore.instance.collection('food_banks');

  // ═══════════════════════════════════════════
  //  DONATIONS — CRUD
  // ═══════════════════════════════════════════

  /// Create — add a new donation
  Future<void> addDonation(Donation donation) async {
    await _donationsCollection.add(donation.toMap());
  }

  /// Read — stream all donations (real-time, newest first)
  Stream<QuerySnapshot> getDonations() {
    return _donationsCollection
        .orderBy('createdAt', descending: true)
        .snapshots();
  }

  /// Read — stream donations filtered by status
  /// Note: removed server-side orderBy to avoid requiring a Firestore
  /// composite index. Sorting is done client-side instead.
  Stream<QuerySnapshot> getDonationsByStatus(String status) {
    return _donationsCollection
        .where('status', isEqualTo: status)
        .snapshots();
  }

  /// Update — change donation status
  Future<void> updateDonationStatus(String docId, DonationStatus status) async {
    await _donationsCollection.doc(docId).update({
      'status': status.name,
    });
  }

  /// Update — recipient claims a donation (status → reserved)
  Future<void> claimDonation(
    String docId, {
    required String recipientName,
    required String recipientContact,
  }) async {
    await _donationsCollection.doc(docId).update({
      'status': DonationStatus.reserved.name,
      'recipientName': recipientName,
      'recipientContact': recipientContact,
      'claimedAt': FieldValue.serverTimestamp(),
      'pickedUpAt': null,
    });
  }

  /// Update — recipient confirms physical pickup (status → pickedUp)
  Future<void> confirmPickup(String docId) async {
    await _donationsCollection.doc(docId).update({
      'status': DonationStatus.pickedUp.name,
      'pickedUpAt': FieldValue.serverTimestamp(),
    });
  }

  /// Update — release a previously claimed donation back to available
  Future<void> releaseDonation(String docId) async {
    await _donationsCollection.doc(docId).update({
      'status': DonationStatus.available.name,
      'recipientName': null,
      'recipientContact': null,
      'claimedAt': null,
      'pickedUpAt': null,
    });
  }

  /// Delete — remove a donation
  Future<void> deleteDonation(String docId) async {
    await _donationsCollection.doc(docId).delete();
  }

  // ═══════════════════════════════════════════
  //  FOOD BANKS — CRUD
  // ═══════════════════════════════════════════

  /// Create — add a new food bank
  Future<void> addFoodBank(FoodBank foodBank) async {
    await _foodBanksCollection.add(foodBank.toMap());
  }

  /// Read — stream all food banks (real-time)
  Stream<QuerySnapshot> getFoodBanks() {
    return _foodBanksCollection
        .orderBy('createdAt', descending: true)
        .snapshots();
  }

  /// Update — modify food bank details
  Future<void> updateFoodBank(String docId, Map<String, dynamic> data) async {
    await _foodBanksCollection.doc(docId).update(data);
  }

  /// Delete — remove a food bank
  Future<void> deleteFoodBank(String docId) async {
    await _foodBanksCollection.doc(docId).delete();
  }

  // ═══════════════════════════════════════════
  //  STATS HELPERS
  // ═══════════════════════════════════════════

  /// Get count of available donations
  Future<int> getAvailableDonationCount() async {
    final snapshot = await _donationsCollection
        .where('status', isEqualTo: 'available')
        .get();
    return snapshot.docs.length;
  }

  /// Get total food bank count
  Future<int> getFoodBankCount() async {
    final snapshot = await _foodBanksCollection.get();
    return snapshot.docs.length;
  }

  /// Get count of rescued (picked up) donations
  Future<int> getRescuedCount() async {
    final snapshot = await _donationsCollection
        .where('status', isEqualTo: 'pickedUp')
        .get();
    return snapshot.docs.length;
  }
}
