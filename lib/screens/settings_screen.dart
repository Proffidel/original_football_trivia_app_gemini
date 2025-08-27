// lib/screens/settings_screen.dart
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:flex_color_scheme/flex_color_scheme.dart';
import '../providers/theme_provider.dart';
import '../providers/game_provider.dart';
import '../services/auth_service.dart';
import '../widgets/display_name_dialog.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final themeProvider = Provider.of<ThemeProvider>(context);
    final gameProvider = Provider.of<GameProvider>(context);
    final displayName = AuthService().getDisplayName();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Settings ⚙️'),
        centerTitle: true,
      ),
      body: ListView(
        padding: const EdgeInsets.all(16.0),
        children: <Widget>[
          // Display Name Section
          Card(
            elevation: 4,
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            margin: const EdgeInsets.only(bottom: 20),
            child: Padding(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Player Profile',
                    style: Theme.of(context)
                        .textTheme
                        .headlineSmall
                        ?.copyWith(fontWeight: FontWeight.bold),
                  ),
                  const Divider(height: 25),
                  ListTile(
                    title: const Text('Display Name'),
                    subtitle: Text(displayName ?? 'Anonymous'),
                    trailing: IconButton(
                      icon: const Icon(Icons.edit),
                      onPressed: () async {
                        final newDisplayName = await showDialog<String>(
                          context: context,
                          builder: (context) =>
                              DisplayNameDialog(initialName: displayName ?? ''),
                        );
                        if (newDisplayName != null &&
                            newDisplayName.isNotEmpty &&
                            newDisplayName != displayName) {
                          await AuthService().setDisplayName(newDisplayName);
                          // No setState here as this is a StatelessWidget.
                          // The HomeScreen will handle its own state update.
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(
                                  'Display name updated to $newDisplayName!'),
                              backgroundColor:
                                  Theme.of(context).colorScheme.primary,
                            ),
                          );
                        }
                      },
                    ),
                  ),
                ],
              ),
            ),
          ),
          // App Theme Section
          Card(
            elevation: 4,
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            margin: const EdgeInsets.only(bottom: 20),
            child: Padding(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'App Theme',
                    style: Theme.of(context)
                        .textTheme
                        .headlineSmall
                        ?.copyWith(fontWeight: FontWeight.bold),
                  ),
                  const Divider(height: 25),
                  ListTile(
                    title: const Text('Dark Mode'),
                    trailing: Switch(
                      value: themeProvider.themeMode == ThemeMode.dark,
                      onChanged: (bool value) {
                        themeProvider.toggleTheme(value);
                      },
                    ),
                  ),
                  ListTile(
                    title: const Text('System Default'),
                    trailing: Switch(
                      value: themeProvider.themeMode == ThemeMode.system,
                      onChanged: (bool value) {
                        themeProvider.setThemeMode(
                            value ? ThemeMode.system : ThemeMode.light);
                      },
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    'Color Scheme',
                    style: Theme.of(context)
                        .textTheme
                        .titleMedium
                        ?.copyWith(fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 10,
                    runSpacing: 10,
                    children: FlexScheme.values.take(6).map((scheme) {
                      // Show first few schemes
                      return ChoiceChip(
                        label: Text(scheme.name),
                        selected: themeProvider.selectedFlexScheme == scheme,
                        onSelected: (selected) {
                          if (selected) {
                            themeProvider.setSelectedFlexScheme(scheme);
                          }
                        },
                        selectedColor:
                            FlexColorScheme.light(scheme: scheme).primary,
                        labelStyle: TextStyle(
                          color: themeProvider.selectedFlexScheme == scheme
                              ? Colors.white
                              : Theme.of(context).colorScheme.onSurface,
                        ),
                      );
                    }).toList(),
                  ),
                ],
              ),
            ),
          ),
          // Sound Control Section
          Card(
            elevation: 4,
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            margin: const EdgeInsets.only(bottom: 20),
            child: Padding(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Sound Control',
                    style: Theme.of(context)
                        .textTheme
                        .headlineSmall
                        ?.copyWith(fontWeight: FontWeight.bold),
                  ),
                  const Divider(height: 25),
                  ListTile(
                    title: const Text('Game Sounds'),
                    trailing: Switch(
                      value: gameProvider.soundEnabled,
                      onChanged: (bool value) {
                        gameProvider.toggleSound();
                      },
                    ),
                  ),
                ],
              ),
            ),
          ),
          // Help/Instructions Section
          Card(
            elevation: 4,
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            child: Padding(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Help / Instructions',
                    style: Theme.of(context)
                        .textTheme
                        .headlineSmall
                        ?.copyWith(fontWeight: FontWeight.bold),
                  ),
                  const Divider(height: 25),
                  ExpansionTile(
                    title: const Text('How to Play Single Player'),
                    children: <Widget>[
                      Padding(
                        padding: const EdgeInsets.all(16.0),
                        child: Text(
                          'Answer questions within 15 seconds. Each correct answer earns you points. If you don\'t answer in time, the app moves to the next question. Aim for the highest score!',
                          style: Theme.of(context).textTheme.bodyMedium,
                        ),
                      ),
                    ],
                  ),
                  ExpansionTile(
                    title: const Text('How to Play Multiplayer (Duel)'),
                    children: <Widget>[
                      Padding(
                        padding: const EdgeInsets.all(16.0),
                        child: Text(
                          '1. One player creates a room and shares the Room ID and their User ID.\n'
                          '2. The other player joins using that Room ID.\n'
                          '3. Once both players are in the lobby, the host (creator of the room) starts the game.\n'
                          '4. Both players answer the same set of timed questions simultaneously.\n'
                          '5. The player with the highest score at the end wins!',
                          style: Theme.of(context).textTheme.bodyMedium,
                        ),
                      ),
                    ],
                  ),
                  ExpansionTile(
                    title: const Text('FAQs'),
                    children: <Widget>[
                      Padding(
                        padding: const EdgeInsets.all(16.0),
                        child: Text(
                          'Q: What happens if I disconnect in multiplayer?\nA: If a player disconnects, the game may become desynchronized. For now, it\'s best to finish the game once started. The host can close the room.\n\n'
                          'Q: Can I change my user ID?\nA: Your user ID is generated anonymously by Firebase and currently cannot be changed directly, but you can change your display name.',
                          style: Theme.of(context).textTheme.bodyMedium,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
