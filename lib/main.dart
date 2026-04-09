import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'firebase_options.dart';


import 'package:food_rescue/screens/dashboard_screen.dart';
import 'package:food_rescue/screens/donate_screen.dart';
import 'package:food_rescue/screens/nearby_screen.dart';
import 'package:food_rescue/screens/food_bank_screen.dart';
import 'package:food_rescue/screens/listing_screen.dart';


import 'package:food_rescue/screens/preferences_screen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );
  
  runApp(const ZeroHungerApp());
}

class ZeroHungerApp extends StatelessWidget {
  const ZeroHungerApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Zero Hunger',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        brightness: Brightness.dark,
        scaffoldBackgroundColor: const Color(0xFF0F1419),
        colorScheme: const ColorScheme.dark(
          primary: Color(0xFF0D7C66),
          secondary: Color(0xFFF59E0B),
          surface: Color(0xFF1A2332),
          error: Color(0xFFEF4444),
        ),
        appBarTheme: const AppBarTheme(
          backgroundColor: Color(0xFF0F1419),
          elevation: 0,
        ),
        bottomNavigationBarTheme: const BottomNavigationBarThemeData(
          backgroundColor: Color(0xFF0F1419),
          selectedItemColor: Color(0xFF14B8A6),
          unselectedItemColor: Colors.white24,
          type: BottomNavigationBarType.fixed, 
          elevation: 0,
          selectedLabelStyle:
          TextStyle(fontSize: 11, fontWeight: FontWeight.w600),
          unselectedLabelStyle: TextStyle(fontSize: 11),
        ),
        snackBarTheme: SnackBarThemeData(
          behavior: SnackBarBehavior.floating,
          shape:
          RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        ),
      ),
      
      home: const MainShell(),
    );
  }
}

class MainShell extends StatefulWidget {
  const MainShell({super.key});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int _currentIndex = 0;

  
  final List<Widget> _screens = const [
    DashboardScreen(),
    DonateScreen(),
    NearbyScreen(),
    FoodBankScreen(),
    ListingScreen(),
    PreferencesScreen(), 
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: AnimatedSwitcher(
        duration: const Duration(milliseconds: 300),
        child: _screens[_currentIndex],
      ),
      bottomNavigationBar: Container(
        decoration: const BoxDecoration(
          border: Border(
            top: BorderSide(color: Colors.white10, width: 0.5),
          ),
        ),
        child: BottomNavigationBar(
          currentIndex: _currentIndex,
          onTap: (i) => setState(() => _currentIndex = i),
          items: const [
            BottomNavigationBarItem(
              icon: Icon(Icons.home_rounded),
              label: 'Home',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.volunteer_activism),
              label: 'Donate',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.explore),
              label: 'Nearby',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.store),
              label: 'Banks',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.list_alt),
              label: 'Listings',
            ),
            
            BottomNavigationBarItem(
              icon: Icon(Icons.settings),
              label: 'Settings',
            ),
          ],
        ),
      ),
    );
  }
}
