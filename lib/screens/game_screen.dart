// lib/screens/game_screen.dart
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/game_provider.dart';
import 'result_screen.dart';

class GameScreen extends StatelessWidget {
  const GameScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Consumer<GameProvider>(
      builder: (context, gameProvider, child) {
        // If no questions are loaded yet, show a loading indicator
        if (gameProvider.questions.isEmpty) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }

        // If game is over, navigate to result screen
        if (gameProvider.currentQuestionIndex >=
                gameProvider.questions.length &&
            gameProvider.multiplayerRoomId == null) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            Navigator.pushReplacement(
              context,
              MaterialPageRoute(
                builder: (context) => ResultScreen(
                  finalScore: gameProvider.score,
                  isMultiplayer: false,
                ),
              ),
            );
          });
          return const SizedBox
              .shrink(); // Return an empty widget while navigating
        }

        final currentQuestion =
            gameProvider.questions[gameProvider.currentQuestionIndex];
        // Filter options based on 50/50 power-up
        final List<String> displayedOptions = currentQuestion.options
            .where((option) =>
                !gameProvider.revealedOptions.contains(option) ||
                option == currentQuestion.correctAnswer)
            .toList();

        return Scaffold(
          appBar: AppBar(
            title: const Text('Trivia Duel'),
            centerTitle: true,
            automaticallyImplyLeading: false, // No back button during game
            actions: [
              Padding(
                padding: const EdgeInsets.only(right: 16.0),
                child: Center(
                  child: Text(
                    'Score: ${gameProvider.score}',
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
                value: gameProvider.timeRemaining / 15,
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
                          'Question ${gameProvider.currentQuestionIndex + 1}/${gameProvider.questions.length}',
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
                      crossAxisCount: 1, // Single column for options
                      childAspectRatio: 4 / 1, // Adjust as needed
                      crossAxisSpacing: 15,
                      mainAxisSpacing: 15,
                    ),
                    // Use displayedOptions.length when 50/50 is active, otherwise currentQuestion.options.length
                    itemCount: gameProvider.revealedOptions.isEmpty
                        ? currentQuestion.options.length
                        : displayedOptions.length,
                    itemBuilder: (context, index) {
                      final option = gameProvider.revealedOptions.isEmpty
                          ? currentQuestion.options[index]
                          : displayedOptions[index];

                      // Determine if the option should be visually "removed" due to 50/50
                      final bool isRemoved =
                          gameProvider.revealedOptions.isNotEmpty &&
                              !displayedOptions.contains(option);

                      return _buildOptionButton(
                        context,
                        option,
                        // Only allow interaction if not "removed"
                        isRemoved
                            ? () {}
                            : () => gameProvider.answerQuestion(option),
                        isRemoved: isRemoved,
                      );
                    },
                  ),
                ),
                const SizedBox(height: 20),
                // Power-up button
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    icon: const Icon(Icons.star),
                    label: Text(
                      gameProvider.hasFiftyFifty
                          ? 'Use 50/50 Power-up'
                          : '50/50 Used',
                      style: const TextStyle(fontSize: 18),
                    ),
                    onPressed: gameProvider.hasFiftyFifty &&
                            gameProvider.revealedOptions.isEmpty
                        ? () => gameProvider.useFiftyFiftyPowerUp(context)
                        : null, // Disable if already used or options already revealed
                    style: ElevatedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                      elevation: 5,
                      backgroundColor: gameProvider.hasFiftyFifty &&
                              gameProvider.revealedOptions.isEmpty
                          ? Theme.of(context).colorScheme.tertiary
                          : Theme.of(context)
                              .colorScheme
                              .onSurface
                              .withOpacity(0.3),
                      foregroundColor: gameProvider.hasFiftyFifty &&
                              gameProvider.revealedOptions.isEmpty
                          ? Theme.of(context).colorScheme.onTertiary
                          : Theme.of(context)
                              .colorScheme
                              .onSurface
                              .withOpacity(0.7),
                    ),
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
      {bool isRemoved = false}) {
    return ElevatedButton(
      onPressed:
          isRemoved ? null : onPressed, // Disable if option is removed by 50/50
      style: ElevatedButton.styleFrom(
        padding: const EdgeInsets.symmetric(vertical: 18, horizontal: 20),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(10),
        ),
        elevation: 5,
        backgroundColor: isRemoved
            ? Theme.of(context)
                .colorScheme
                .errorContainer
                .withOpacity(0.5) // Dim removed options
            : Theme.of(context).colorScheme.secondaryContainer,
        foregroundColor: isRemoved
            ? Theme.of(context).colorScheme.onErrorContainer.withOpacity(0.7)
            : Theme.of(context).colorScheme.onSecondaryContainer,
      ),
      child: Text(
        option,
        textAlign: TextAlign.center,
        style: Theme.of(context).textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w600,
              decoration:
                  isRemoved ? TextDecoration.lineThrough : TextDecoration.none,
              color: isRemoved
                  ? Theme.of(context)
                      .colorScheme
                      .onErrorContainer
                      .withOpacity(0.7)
                  : null,
            ),
      ),
    );
  }
}
