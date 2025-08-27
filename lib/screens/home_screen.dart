// lib/screens/home_screen.dart
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/game_provider.dart';
import '../services/auth_service.dart'; // Import AuthService
import 'game_screen.dart';
import 'leaderboard_screen.dart';
import 'settings_screen.dart';
import 'multiplayer_lobby_screen.dart';
import '../widgets/display_name_dialog.dart'; // Import the new widget

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  String? _selectedCategory;

  @override
  void initState() {
    super.initState();
    // Initialize selected category with the default from provider
    final gameProvider = Provider.of<GameProvider>(context, listen: false);
    _selectedCategory = gameProvider.selectedCategory;
  }

  @override
  Widget build(BuildContext context) {
    final gameProvider = Provider.of<GameProvider>(context, listen: false);
    final userId = AuthService().getCurrentUserId();
    final displayName = AuthService().getDisplayName();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Football Trivia Duel ⚽'),
        centerTitle: true,
        actions: [
          IconButton(
            icon: const Icon(Icons.settings),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => const SettingsScreen()),
              );
            },
          ),
        ],
      ),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: <Widget>[
              // User ID and Display Name
              if (userId != null)
                Column(
                  children: [
                    Text(
                      'Your User ID: $userId', // Display full user ID
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                    const SizedBox(height: 10),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          'Display Name: ${displayName ?? 'Anonymous'}',
                          textAlign: TextAlign.center,
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                        IconButton(
                          icon: const Icon(Icons.edit, size: 20),
                          onPressed: () async {
                            final newDisplayName = await showDialog<String>(
                              context: context,
                              builder: (context) => DisplayNameDialog(
                                  initialName: displayName ?? ''),
                            );
                            if (newDisplayName != null &&
                                newDisplayName.isNotEmpty &&
                                newDisplayName != displayName) {
                              await AuthService()
                                  .setDisplayName(newDisplayName);
                              setState(() {
                                // Rebuild to show updated display name
                              });
                            }
                          },
                        ),
                      ],
                    ),
                  ],
                ),
              const SizedBox(height: 30),

              // Category Selection for Single Player
              DropdownButtonFormField<String>(
                initialValue: _selectedCategory,
                decoration: InputDecoration(
                  labelText: 'Select Category',
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  prefixIcon: const Icon(Icons.category),
                ),
                items: gameProvider.availableCategories.map((category) {
                  return DropdownMenuItem(
                    value: category,
                    child: Text(category),
                  );
                }).toList(),
                onChanged: (String? newValue) {
                  setState(() {
                    _selectedCategory = newValue;
                  });
                  gameProvider.setSelectedCategory(newValue);
                },
                isExpanded: true,
              ),
              const SizedBox(height: 20),

              _buildGameModeButton(
                context,
                'Single Player',
                Icons.person,
                () async {
                  await gameProvider.initializeSinglePlayerGame();
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (context) => const GameScreen()),
                  );
                },
              ),
              const SizedBox(height: 20),
              _buildGameModeButton(
                context,
                'Multiplayer Duel',
                Icons.people,
                () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                        builder: (context) => const MultiplayerLobbyScreen()),
                  );
                },
              ),
              const SizedBox(height: 20),
              _buildGameModeButton(
                context,
                'Leaderboard',
                Icons.leaderboard,
                () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                        builder: (context) => const LeaderboardScreen()),
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildGameModeButton(BuildContext context, String title, IconData icon,
      VoidCallback onPressed) {
    return SizedBox(
      width: double.infinity, // Make buttons full width
      child: ElevatedButton.icon(
        icon: Icon(icon, size: 28),
        label: Text(title, style: const TextStyle(fontSize: 20)),
        onPressed: onPressed,
        style: ElevatedButton.styleFrom(
          padding: const EdgeInsets.symmetric(vertical: 18, horizontal: 24),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          elevation: 8,
          shadowColor: Theme.of(context).colorScheme.primary.withOpacity(0.5),
        ),
      ),
    );
  }
}
