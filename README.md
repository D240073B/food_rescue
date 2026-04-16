# Food Rescue (Zero Hunger)

Food Rescue is a Flutter + Firebase mobile app that helps reduce food waste by connecting food donors, rescuers, and food banks.

## Summary

The app allows users to post food donations, browse live listings, reserve and pick up donations, discover nearby opportunities, and track impact through rescue metrics.

## Main Features

- Dashboard with live impact stats (Active, Food Banks, Rescued)
- Donation submission flow with category, quantity, and pickup location
- Listings management with status workflow:
  - available -> reserved -> pickedUp
- One-tap Pick Up action on listings
- Real-time rescued count based on picked up donations
- Nearby view powered by device location
- Food bank registry and browsing
- Smart recommendation insights for rescue coordination

## Tech Stack

- Flutter (Material, dark theme UI)
- Firebase Core
- Cloud Firestore (real-time data)
- Geolocator + Geocoding (distance and location features)

## App Navigation

Bottom navigation tabs:

- Home (Dashboard)
- Donate
- Nearby
- Banks
- Listings

## Data Model (high level)

Firestore collections used:

- donations
- food_banks

Donation statuses:

- available
- reserved
- pickedUp
- expired

## Run Locally

Prerequisites:

- Flutter SDK (matching project Dart SDK constraints)
- Firebase project configured for this app

Steps:

1. Install dependencies:
	flutter pub get
2. Ensure Firebase config files are present (already included in this repository setup).
3. Run app:
	flutter run

## Notes

- The app uses real-time Firestore streams for listings and key dashboard metrics.
- Rescue impact is counted from donations with status pickedUp.
