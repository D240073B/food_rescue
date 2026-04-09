import 'package:food_rescue/models/donation.dart';
import 'package:food_rescue/models/food_bank.dart';
import 'package:food_rescue/services/location_service.dart';

/// A local AI matching engine that provides smart recommendations
/// for food rescue coordination — no external API required.
class AiService {
  final LocationService _locationService = LocationService();

  /// Score a donation by urgency (higher = more urgent to rescue).
  /// Factors: time until expiry, quantity available.
  double getPriorityScore(Donation donation) {
    double score = 0;

    // Expiry urgency (0–50 points)
    if (donation.expiryTime != null) {
      final hoursLeft =
          donation.expiryTime!.difference(DateTime.now()).inHours;
      if (hoursLeft <= 0) {
        score += 0; // Already expired
      } else if (hoursLeft <= 2) {
        score += 50; // Critical
      } else if (hoursLeft <= 6) {
        score += 40;
      } else if (hoursLeft <= 12) {
        score += 30;
      } else if (hoursLeft <= 24) {
        score += 20;
      } else {
        score += 10;
      }
    } else {
      score += 15; // No expiry set, medium priority
    }

    // Quantity bonus (0–30 points)
    if (donation.quantity >= 50) {
      score += 30;
    } else if (donation.quantity >= 20) {
      score += 20;
    } else if (donation.quantity >= 5) {
      score += 10;
    } else {
      score += 5;
    }

    // Category bonus — perishables score higher
    if (donation.category == FoodCategory.cooked) {
      score += 20;
    } else if (donation.category == FoodCategory.bakery) {
      score += 15;
    } else if (donation.category == FoodCategory.raw) {
      score += 10;
    }

    return score;
  }

  /// Match donations to the best food bank by proximity + category overlap.
  /// Returns food banks sorted by match score (highest first).
  List<Map<String, dynamic>> matchDonationsToFoodBanks({
    required List<Donation> donations,
    required List<FoodBank> foodBanks,
    required double userLat,
    required double userLng,
  }) {
    if (foodBanks.isEmpty || donations.isEmpty) return [];

    final List<Map<String, dynamic>> results = [];

    for (final bank in foodBanks) {
      double matchScore = 0;

      // Proximity score (0–40) — closer = better
      final distKm = _locationService.calculateDistanceKm(
        userLat,
        userLng,
        bank.latitude,
        bank.longitude,
      );
      if (distKm <= 1) {
        matchScore += 40;
      } else if (distKm <= 3) {
        matchScore += 30;
      } else if (distKm <= 5) {
        matchScore += 20;
      } else if (distKm <= 10) {
        matchScore += 10;
      }

      // Category overlap score (0–30)
      int categoryMatches = 0;
      for (final donation in donations) {
        if (bank.acceptedCategories.contains(donation.category.name)) {
          categoryMatches++;
        }
      }
      matchScore += (categoryMatches / donations.length * 30).clamp(0, 30);

      // Active bonus
      if (bank.isActive) matchScore += 10;

      results.add({
        'foodBank': bank,
        'score': matchScore,
        'distanceKm': distKm,
      });
    }

    results.sort((a, b) => (b['score'] as double).compareTo(a['score'] as double));
    return results;
  }

  /// Sort donations by distance for optimal pickup route.
  List<Donation> suggestOptimalRoute({
    required List<Donation> donations,
    required double userLat,
    required double userLng,
  }) {
    final sorted = List<Donation>.from(donations);
    sorted.sort((a, b) {
      final distA = _locationService.calculateDistanceKm(
        userLat, userLng, a.latitude, a.longitude,
      );
      final distB = _locationService.calculateDistanceKm(
        userLat, userLng, b.latitude, b.longitude,
      );
      return distA.compareTo(distB);
    });
    return sorted;
  }

  /// Generate smart text recommendations based on current data.
  List<String> getSmartRecommendations({
    required List<Donation> donations,
    required List<FoodBank> foodBanks,
    required double userLat,
    required double userLng,
  }) {
    final List<String> tips = [];

    if (donations.isEmpty && foodBanks.isEmpty) {
      tips.add('🌱 Start by adding a donation or registering a local food bank!');
      return tips;
    }

    // Urgency check
    final urgent = donations.where((d) {
      if (d.expiryTime == null) return false;
      return d.expiryTime!.difference(DateTime.now()).inHours <= 3;
    }).toList();
    if (urgent.isNotEmpty) {
      tips.add(
        '⚠️ ${urgent.length} donation${urgent.length > 1 ? 's' : ''} expiring within 3 hours — rescue needed!',
      );
    }

    // Nearby donations
    final nearby = donations.where((d) {
      final dist = _locationService.calculateDistanceKm(
        userLat, userLng, d.latitude, d.longitude,
      );
      return dist <= 3;
    }).toList();
    if (nearby.isNotEmpty) {
      tips.add('📍 ${nearby.length} donation${nearby.length > 1 ? 's' : ''} within 3 km of you.');
    }

    // Food bank match
    if (foodBanks.isNotEmpty && donations.isNotEmpty) {
      final matches = matchDonationsToFoodBanks(
        donations: donations,
        foodBanks: foodBanks,
        userLat: userLat,
        userLng: userLng,
      );
      if (matches.isNotEmpty) {
        final best = matches.first;
        final bank = best['foodBank'] as FoodBank;
        final dist = (best['distanceKm'] as double).toStringAsFixed(1);
        tips.add('🏪 Best match: ${bank.name} ($dist km away)');
      }
    }

    // Category insight
    final Map<FoodCategory, int> catCounts = {};
    for (final d in donations) {
      catCounts[d.category] = (catCounts[d.category] ?? 0) + 1;
    }
    if (catCounts.isNotEmpty) {
      final topCat = catCounts.entries.reduce(
        (a, b) => a.value >= b.value ? a : b,
      );
      tips.add('🍽️ Most donated: ${topCat.key.name} (${topCat.value} listings)');
    }

    if (tips.isEmpty) {
      tips.add('✅ All systems running — keep rescuing food!');
    }

    return tips;
  }
}
