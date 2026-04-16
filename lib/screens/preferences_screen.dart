import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

class PreferencesScreen extends StatefulWidget {
  const PreferencesScreen({super.key});

  @override
  State<PreferencesScreen> createState() => _PreferencesScreenState();
}

class _PreferencesScreenState extends State<PreferencesScreen> {
  double _prefDistance = 50.0;
  bool _prefHalal = false;
  bool _prefVegetarian = false;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadPreferences();
  }

  Future<void> _loadPreferences() async {
    final prefs = await SharedPreferences.getInstance();
    if (!mounted) return;
    setState(() {
      _prefDistance = prefs.getDouble('pref_distance') ?? 50.0;
      _prefHalal = prefs.getBool('pref_halal') ?? false;
      _prefVegetarian = prefs.getBool('pref_vegetarian') ?? false;
      _isLoading = false;
    });
  }

  Future<void> _savePreferences() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setDouble('pref_distance', _prefDistance);
    await prefs.setBool('pref_halal', _prefHalal);
    await prefs.setBool('pref_vegetarian', _prefVegetarian);
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('✅ Preferences saved!'),
          backgroundColor: Color(0xFF22C55E),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // ── Header ──
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 56, 20, 0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Settings',
                  style: TextStyle(
                      color: Colors.white,
                      fontSize: 26,
                      fontWeight: FontWeight.bold)),
              const SizedBox(height: 4),
              const Text(
                'Customize your food preferences.',
                style: TextStyle(color: Colors.white38, fontSize: 13),
              ),
            ],
          ),
        ),
        const SizedBox(height: 24),

        // ── Content ──
        Expanded(
          child: _isLoading
              ? const Center(
                  child: CircularProgressIndicator(
                      color: Color(0xFF14B8A6)))
              : ListView(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  children: [
                    // ── Distance Section ──
                    _SectionCard(
                      icon: Icons.location_on_outlined,
                      title: 'Maximum Distance',
                      subtitle: '${_prefDistance.toInt()} km radius',
                      child: Column(
                        children: [
                          SliderTheme(
                            data: SliderThemeData(
                              activeTrackColor: const Color(0xFF14B8A6),
                              inactiveTrackColor:
                                  const Color(0xFF14B8A6).withAlpha(30),
                              thumbColor: const Color(0xFF14B8A6),
                              overlayColor:
                                  const Color(0xFF14B8A6).withAlpha(30),
                              valueIndicatorColor: const Color(0xFF14B8A6),
                              valueIndicatorTextStyle: const TextStyle(
                                  color: Colors.white, fontSize: 12),
                            ),
                            child: Slider(
                              value: _prefDistance,
                              min: 1,
                              max: 100,
                              divisions: 99,
                              label: '${_prefDistance.toInt()} km',
                              onChanged: (v) =>
                                  setState(() => _prefDistance = v),
                            ),
                          ),
                          Row(
                            mainAxisAlignment:
                                MainAxisAlignment.spaceBetween,
                            children: [
                              Text('1 km',
                                  style: TextStyle(
                                      color: Colors.white.withAlpha(80),
                                      fontSize: 11)),
                              Text('100 km',
                                  style: TextStyle(
                                      color: Colors.white.withAlpha(80),
                                      fontSize: 11)),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),

                    // ── Dietary Preferences ──
                    _SectionCard(
                      icon: Icons.restaurant_menu,
                      title: 'Dietary Preferences',
                      subtitle: 'Filter donations by dietary needs',
                      child: Column(
                        children: [
                          _PreferenceToggle(
                            icon: Icons.verified_outlined,
                            label: 'Halal Only',
                            description:
                                'Hide non-halal food items (pork, bacon, lard)',
                            value: _prefHalal,
                            activeColor: const Color(0xFF22C55E),
                            onChanged: (v) =>
                                setState(() => _prefHalal = v),
                          ),
                          Divider(
                              color: Colors.white.withAlpha(10),
                              height: 1),
                          _PreferenceToggle(
                            icon: Icons.eco_outlined,
                            label: 'Vegetarian Only',
                            description:
                                'Hide meat-based food items (chicken, beef, fish)',
                            value: _prefVegetarian,
                            activeColor: const Color(0xFF22C55E),
                            onChanged: (v) =>
                                setState(() => _prefVegetarian = v),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 24),

                    // ── Save Button ──
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF0D7C66),
                          padding:
                              const EdgeInsets.symmetric(vertical: 16),
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14)),
                          elevation: 0,
                        ),
                        onPressed: _savePreferences,
                        child: const Text('Save Preferences',
                            style: TextStyle(
                                color: Colors.white,
                                fontSize: 15,
                                fontWeight: FontWeight.bold)),
                      ),
                    ),
                    const SizedBox(height: 32),
                  ],
                ),
        ),
      ],
    );
  }
}

// ─────────────────────────────────────────────────────────────
//  Section Card
// ─────────────────────────────────────────────────────────────
class _SectionCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final Widget child;

  const _SectionCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFF1A2332),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white.withAlpha(12)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: const Color(0xFF0D7C66).withAlpha(30),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(icon,
                    color: const Color(0xFF14B8A6), size: 20),
              ),
              const SizedBox(width: 12),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title,
                      style: const TextStyle(
                          color: Colors.white,
                          fontSize: 15,
                          fontWeight: FontWeight.w600)),
                  const SizedBox(height: 2),
                  Text(subtitle,
                      style: const TextStyle(
                          color: Colors.white38, fontSize: 12)),
                ],
              ),
            ],
          ),
          const SizedBox(height: 16),
          child,
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────
//  Preference Toggle Row
// ─────────────────────────────────────────────────────────────
class _PreferenceToggle extends StatelessWidget {
  final IconData icon;
  final String label;
  final String description;
  final bool value;
  final Color activeColor;
  final ValueChanged<bool> onChanged;

  const _PreferenceToggle({
    required this.icon,
    required this.label,
    required this.description,
    required this.value,
    required this.activeColor,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Row(
        children: [
          Icon(icon,
              color: value ? activeColor : Colors.white38, size: 20),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label,
                    style: const TextStyle(
                        color: Colors.white,
                        fontSize: 14,
                        fontWeight: FontWeight.w500)),
                const SizedBox(height: 2),
                Text(description,
                    style: const TextStyle(
                        color: Colors.white30, fontSize: 11)),
              ],
            ),
          ),
          Switch(
            value: value,
            onChanged: onChanged,
            activeThumbColor: activeColor,
            activeTrackColor: activeColor.withAlpha(80),
            inactiveThumbColor: Colors.white38,
            inactiveTrackColor: Colors.white.withAlpha(15),
          ),
        ],
      ),
    );
  }
}
