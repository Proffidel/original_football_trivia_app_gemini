// lib/screens/multiplayer_game_screen.dart
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/game_provider.dart';
import 'result_screen.dart';

class MultiplayerGameScreen extends StatefulWidget {
  const MultiplayerGameScreen({super.key});

  @override
  State<MultiplayerGameScreen> createState() => _MultiplayerGameScreenState();
}

class _MultiplayerGameScreenState extends State<MultiplayerGameScreen> {
  String? _selectedOption;

  @override
  Widget build(BuildContext context) {
    return Consumer<GameProvider>(
      builder: (context, gameProvider, child) {
        final room = gameProvider.currentGameRoom;
        final userId = gameProvider.currentUserId;

        // Ensure room and questions are loaded
        if (room == null || room.questions.isEmpty) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }

        // Navigate to result screen if game is finished
        if (room.state == 'finished') {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            // Ensure we don't push the result screen multiple times
            if (!ModalRoute.of(context)!.isCurrent ||
                ModalRoute.of(context)!.settings.name != '/resultScreen') {
              Navigator.pushReplacement(
                context,
                MaterialPageRoute(
                  builder: (context) => ResultScreen(
                    finalScore: room.scores[userId!] ?? 0,
                    isMultiplayer: true,
                    multiplayerRoom: room,
                  ),
                  settings: const RouteSettings(name: '/resultScreen'),
                ),
              );
            }
          });
          return const SizedBox.shrink();
        }

        // Check if current question index is valid
        if (room.currentQuestionIndex >= room.questions.length) {
          // This state should ideally be caught by 'finished' state
          return const Scaffold(
            body: Center(
                child: Text('Game ended prematurely or no more questions.')),
          );
        }

        final currentQuestion = room.questions[room.currentQuestionIndex];

        return Scaffold(
          appBar: AppBar(
            title: const Text('Multiplayer Duel'),
            centerTitle: true,
            automaticallyImplyLeading: false,
            actions: [
              Padding(
                padding: const EdgeInsets.only(right: 16.0),
                child: Center(
                  child: Text(
                    'Your Score: ${room.scores[userId] ?? 0}',
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                          color: Theme.of(context).colorScheme.onPrimary,
                        ),
                  ),
                ),
              ),
            ],
            bottom: PreferredSize(
              preferredSize: const Size.fromHeight(4.0),
              child: LinearProgressIndicator(
                value: gameProvider.timeRemaining /
                    15, // Using local timer for UI feedback
                backgroundColor: Colors.grey[300],
                valueColor: AlwaysStoppedAnimation<Color>(
                  gameProvider.timeRemaining > 5 ? Colors.green : Colors.red,
                ),
              ),
            ),
          ),
          body: Padding(
            padding: const EdgeInsets.all(20.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                // Opponent scores
                Card(
                  elevation: 4,
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10)),
                  margin: const EdgeInsets.only(bottom: 15),
                  child: Padding(
                    padding: const EdgeInsets.all(10.0),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceAround,
                      children: room.players.map((player) {
                        return Column(
                          children: [
                            Text(
                              player == userId
                                  ? 'You'
                                  : gameProvider.getPlayerDisplayName(
                                      player), // Use display name
                              style: Theme.of(context).textTheme.titleSmall,
                            ),
                            Text(
                              'Score: ${room.scores[player] ?? 0}',
                              style: Theme.of(context)
                                  .textTheme
                                  .titleMedium
                                  ?.copyWith(fontWeight: FontWeight.bold),
                            ),
                          ],
                        );
                      }).toList(),
                    ),
                  ),
                ),
                // Question Text
                Card(
                  elevation: 6,
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(15)),
                  margin: const EdgeInsets.only(bottom: 25),
                  child: Padding(
                    padding: const EdgeInsets.all(20.0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Question ${room.currentQuestionIndex + 1}/${room.questions.length}',
                          style: Theme.of(context)
                              .textTheme
                              .bodySmall
                              ?.copyWith(
                                color: Theme.of(context).colorScheme.primary,
                                fontWeight: FontWeight.bold,
                              ),
                        ),
                        const SizedBox(height: 10),
                        Text(
                          currentQuestion.question,
                          style: Theme.of(context)
                              .textTheme
                              .headlineSmall
                              ?.copyWith(
                                fontWeight: FontWeight.bold,
                              ),
                          textAlign: TextAlign.center,
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 20),
                // Options
                Expanded(
                  child: GridView.builder(
                    gridDelegate:
                        const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 1,
                      childAspectRatio: 4 / 1,
                      crossAxisSpacing: 15,
                      mainAxisSpacing: 15,
                    ),
                    itemCount: currentQuestion.options.length,
                    itemBuilder: (context, index) {
                      final option = currentQuestion.options[index];
                      bool isSelected = _selectedOption == option;
                      return _buildOptionButton(
                        context,
                        option,
                        () {
                          setState(() {
                            _selectedOption = option; // Select option visually
                          });
                          gameProvider.answerQuestion(option); // Process answer
                          _selectedOption =
                              null; // Clear selection after answer
                        },
                        isSelected: isSelected,
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildOptionButton(
      BuildContext context, String option, VoidCallback onPressed,
      {bool isSelected = false}) {
    return ElevatedButton(
      onPressed: onPressed,
      style: ElevatedButton.styleFrom(
        padding: const EdgeInsets.symmetric(vertical: 18, horizontal: 20),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(10),
        ),
        elevation: 5,
        backgroundColor: isSelected
            ? Theme.of(context).colorScheme.primary // Highlight selected option
            : Theme.of(context).colorScheme.secondaryContainer,
        foregroundColor: isSelected
            ? Theme.of(context).colorScheme.onPrimary
            : Theme.of(context).colorScheme.onSecondaryContainer,
      ),
      child: Text(
        option,
        textAlign: TextAlign.center,
        style: Theme.of(context).textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w600,
            ),
      ),
    );
  }
}
