// lib/screens/multiplayer_lobby_screen.dart
import 'package:flutter/material.dart';
import 'package:flutter/services.dart'; // For Clipboard
import 'package:provider/provider.dart';
import '../providers/game_provider.dart';
import 'multiplayer_game_screen.dart';

class MultiplayerLobbyScreen extends StatefulWidget {
  const MultiplayerLobbyScreen({super.key});

  @override
  State<MultiplayerLobbyScreen> createState() => _MultiplayerLobbyScreenState();
}

class _MultiplayerLobbyScreenState extends State<MultiplayerLobbyScreen> {
  final TextEditingController _roomIdController = TextEditingController();
  String? _displayRoomId;
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    final gameProvider = Provider.of<GameProvider>(context, listen: false);
    // If we're coming back to lobby, reset game state and clear existing room.
    // This is important for new games.
    gameProvider.resetGame();
  }

  @override
  void dispose() {
    _roomIdController.dispose();
    super.dispose();
  }

  void _createRoom() async {
    setState(() {
      _isLoading = true;
    });
    final gameProvider = Provider.of<GameProvider>(context, listen: false);
    String? roomId = await gameProvider.createMultiplayerRoom(context);
    setState(() {
      _displayRoomId = roomId;
    });
    // No need to call _listenForGameStart() here, GameProvider handles it internally.
      setState(() {
      _isLoading = false;
    });
  }

  void _joinRoom() async {
    final roomId = _roomIdController.text.trim();
    if (roomId.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content: Text('Please enter a Room ID.'),
            backgroundColor: Colors.red),
      );
      return;
    }

    setState(() {
      _isLoading = true;
    });

    final gameProvider = Provider.of<GameProvider>(context, listen: false);
    bool success = await gameProvider.joinMultiplayerRoom(context, roomId);
    if (success) {
      setState(() {
        _displayRoomId = roomId; // To show that they are in a room
      });
      // No need to call _listenForGameStart() here, GameProvider handles it internally.
    }
    setState(() {
      _isLoading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Multiplayer Lobby 🤝'),
        centerTitle: true,
      ),
      body: Consumer<GameProvider>(
        // Listen to GameProvider changes
        builder: (context, gameProvider, child) {
          // Check for navigation condition here
          if (gameProvider.currentGameRoom != null &&
              gameProvider.currentGameRoom!.state == 'playing' &&
              mounted) {
            WidgetsBinding.instance.addPostFrameCallback((_) {
              // Ensure we don't push the game screen multiple times
              if (!ModalRoute.of(context)!.isCurrent ||
                  ModalRoute.of(context)!.settings.name != '/multiplayerGame') {
                Navigator.pushReplacement(
                  context,
                  MaterialPageRoute(
                      builder: (context) => const MultiplayerGameScreen(),
                      settings: const RouteSettings(name: '/multiplayerGame')),
                );
              }
            });
          }

          // Build the rest of the lobby UI
          return Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24.0),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: <Widget>[
                  Text(
                    'Your Display Name: ${gameProvider.currentUserDisplayName ?? 'Anonymous'}',
                    style: Theme.of(context).textTheme.titleMedium,
                    textAlign: TextAlign.center,
                  ),
                  Text(
                    'Your User ID: ${gameProvider.currentUserId ?? 'N/A'}', // Full user ID
                    style: Theme.of(context).textTheme.bodySmall,
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 30),
                  Card(
                    elevation: 6,
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(15)),
                    child: Padding(
                      padding: const EdgeInsets.all(20.0),
                      child: Column(
                        children: [
                          Text(
                            'Create a New Room',
                            style: Theme.of(context)
                                .textTheme
                                .headlineSmall
                                ?.copyWith(fontWeight: FontWeight.bold),
                          ),
                          const SizedBox(height: 20),
                          if (_displayRoomId == null)
                            _buildLobbyButton(
                              context,
                              'Create Room',
                              Icons.add_circle_outline,
                              _createRoom,
                              isLoading: _isLoading,
                            )
                          else
                            Column(
                              children: [
                                Text(
                                  'Room ID:',
                                  style: Theme.of(context).textTheme.titleSmall,
                                ),
                                Text(
                                  _displayRoomId!,
                                  style: Theme.of(context)
                                      .textTheme
                                      .titleLarge
                                      ?.copyWith(fontWeight: FontWeight.bold),
                                  textAlign: TextAlign.center,
                                ),
                                const SizedBox(height: 10),
                                ElevatedButton.icon(
                                  icon: const Icon(Icons.copy),
                                  label: const Text('Copy Room ID'),
                                  onPressed: () {
                                    Clipboard.setData(
                                        ClipboardData(text: _displayRoomId!));
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      const SnackBar(
                                          content: Text(
                                              'Room ID copied to clipboard!'),
                                          backgroundColor: Colors.blue),
                                    );
                                  },
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor:
                                        Theme.of(context).colorScheme.tertiary,
                                    foregroundColor: Theme.of(context)
                                        .colorScheme
                                        .onTertiary,
                                  ),
                                ),
                                const SizedBox(height: 20),
                                // Display players in the room
                                if (gameProvider.currentGameRoom != null)
                                  Column(
                                    children: [
                                      Text(
                                        'Players in Room:',
                                        style: Theme.of(context)
                                            .textTheme
                                            .titleMedium,
                                      ),
                                      ...gameProvider.currentGameRoom!.players
                                          .map((playerId) => Text(
                                                gameProvider
                                                    .getPlayerDisplayName(
                                                        playerId),
                                                style: Theme.of(context)
                                                    .textTheme
                                                    .bodyLarge,
                                              ))
                                          ,
                                      const SizedBox(height: 10),
                                      if (gameProvider.currentGameRoom!.players
                                                  .length ==
                                              2 &&
                                          gameProvider.currentUserId ==
                                              gameProvider
                                                  .currentGameRoom!.players[0])
                                        _buildLobbyButton(
                                          context,
                                          'Start Game',
                                          Icons.play_arrow,
                                          () => gameProvider
                                              .startMultiplayerGame(context),
                                          isLoading: _isLoading,
                                        )
                                      else if (gameProvider.currentUserId !=
                                              gameProvider.currentGameRoom!
                                                  .players[0] &&
                                          gameProvider.currentGameRoom!.players
                                                  .length <
                                              2)
                                        Text('Waiting for host to start...',
                                            style: Theme.of(context)
                                                .textTheme
                                                .titleMedium)
                                      else if (gameProvider.currentUserId ==
                                              gameProvider.currentGameRoom!
                                                  .players[0] &&
                                          gameProvider.currentGameRoom!.players
                                                  .length <
                                              2)
                                        Text('Waiting for opponent to join...',
                                            style: Theme.of(context)
                                                .textTheme
                                                .titleMedium),
                                    ],
                                  ),
                              ],
                            ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 40),
                  Card(
                    elevation: 6,
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(15)),
                    child: Padding(
                      padding: const EdgeInsets.all(20.0),
                      child: Column(
                        children: [
                          Text(
                            'Join an Existing Room',
                            style: Theme.of(context)
                                .textTheme
                                .headlineSmall
                                ?.copyWith(fontWeight: FontWeight.bold),
                          ),
                          const SizedBox(height: 20),
                          TextField(
                            controller: _roomIdController,
                            decoration: InputDecoration(
                              labelText: 'Enter Room ID',
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(10),
                              ),
                              prefixIcon: const Icon(Icons.meeting_room),
                            ),
                          ),
                          const SizedBox(height: 20),
                          _buildLobbyButton(
                            context,
                            'Join Room',
                            Icons.group_add,
                            _joinRoom,
                            isLoading: _isLoading,
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildLobbyButton(
      BuildContext context, String title, IconData icon, VoidCallback onPressed,
      {bool isLoading = false}) {
    return SizedBox(
      width: double.infinity,
      child: ElevatedButton.icon(
        icon: isLoading
            ? const SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(color: Colors.white))
            : Icon(icon),
        label: Text(title, style: const TextStyle(fontSize: 18)),
        onPressed: isLoading ? null : onPressed,
        style: ElevatedButton.styleFrom(
          padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 20),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
          elevation: 5,
        ),
      ),
    );
  }
}
