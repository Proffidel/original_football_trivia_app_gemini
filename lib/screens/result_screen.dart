// lib/screens/result_screen.dart
import 'package:flutter/material.dart';
import 'package:lottie/lottie.dart'; // Import Lottie for animations
import 'package:provider/provider.dart';
import '../providers/game_provider.dart';
import '../models/game_room.dart';
import 'home_screen.dart';

class ResultScreen extends StatelessWidget {
  final int finalScore;
  final bool isMultiplayer;
  final GameRoom? multiplayerRoom;

  const ResultScreen({
    super.key,
    required this.finalScore,
    this.isMultiplayer = false,
    this.multiplayerRoom,
  });

  @override
  Widget build(BuildContext context) {
    final gameProvider = Provider.of<GameProvider>(context, listen: false);
    final userId = gameProvider.currentUserId;

    String titleText = 'Game Over!';
    String messageText = 'Your Score: $finalScore points';
    String? winnerMessage;
    bool isWinner = false;
    String winnerDisplayName = '';

    if (isMultiplayer && multiplayerRoom != null) {
      final String? winnerId = gameProvider
          .getMultiplayerWinner(); // This needs to be called on a final, complete room state

      if (winnerId == 'Tie') {
        winnerMessage = 'It\'s a Tie!';
        isWinner = false;
        winnerDisplayName = 'No single winner';
      } else if (winnerId != null) {
        winnerDisplayName = gameProvider.getPlayerDisplayName(winnerId);
        if (winnerId == userId) {
          winnerMessage = 'You Win!';
          isWinner = true;
        } else {
          winnerMessage = '$winnerDisplayName Wins!';
          isWinner = false;
        }
      } else {
        winnerMessage = 'Multiplayer Result'; // Fallback
      }

      final Map<String, int> scores = multiplayerRoom!.scores;
      List<String> scoreDetails = [];
      scores.forEach((playerId, score) {
        scoreDetails.add(
            '${gameProvider.getPlayerDisplayName(playerId)}: $score points');
      });
      messageText = scoreDetails.join('\n');
      titleText = 'Match Result';
    } else {
      titleText = 'Single Player Game Over!';
      isWinner = true; // Assume single player always "wins" their own game
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(titleText),
        centerTitle: true,
        automaticallyImplyLeading: false, // No back button from results
      ),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: <Widget>[
              if (winnerMessage != null) ...[
                Text(
                  winnerMessage,
                  style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                        color: isWinner
                            ? Colors.green
                            : (winnerMessage == 'It\'s a Tie!'
                                ? Colors.orange
                                : Colors.redAccent),
                      ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 20),
              ],
              Text(
                messageText,
                style: Theme.of(context).textTheme.headlineSmall,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 30),
              if (isWinner ||
                  !isMultiplayer) // Show trophy for single player win or if you are the multiplayer winner
                Lottie.network(
                  // Use a placeholder Lottie animation
                  'https://lottie.host/81b28292-690a-45c1-965a-8b1e0ec5370d/6s0c6c4c0U.json', // Placeholder trophy animation
                  width: 200,
                  height: 200,
                  fit: BoxFit.cover,
                  repeat: true,
                ),
              const SizedBox(height: 40),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  icon: const Icon(Icons.home),
                  label: const Text('Back to Home',
                      style: TextStyle(fontSize: 18)),
                  onPressed: () {
                    gameProvider.resetGame(); // Reset game state
                    Navigator.pushAndRemoveUntil(
                      context,
                      MaterialPageRoute(
                          builder: (context) => const HomeScreen()),
                      (Route<dynamic> route) => false,
                    );
                  },
                  style: ElevatedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(
                        vertical: 16, horizontal: 24),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    elevation: 8,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
