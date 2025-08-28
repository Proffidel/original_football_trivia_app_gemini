// lib/screens/game_screen.dart
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/game_provider.dart';
import 'result_screen.dart';
import 'home_screen.dart'; // Import HomeScreen for navigation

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

        // If game is over, navigate to result screen (single player)
        // This condition now correctly triggers after the last question is processed
        if (gameProvider.currentQuestionIndex >= gameProvider.questions.length && gameProvider.multiplayerRoomId == null) {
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
          return const SizedBox.shrink(); // Return an empty widget while navigating
        }

        final currentQuestion = gameProvider.questions[gameProvider.currentQuestionIndex];
        // Filter options based on 50/50 power-up
        final List<String> displayedOptions = currentQuestion.options
            .where((option) => !gameProvider.revealedOptions.contains(option) || option == currentQuestion.correctAnswer)
            .toList();

        return Scaffold(
          appBar: AppBar(
            title: const Text('Trivia Duel'),
            centerTitle: true,
            automaticallyImplyLeading: false, // No back button during game
            actions: [
              // Pause/Play Button (only for single-player)
              if (gameProvider.multiplayerRoomId == null)
                IconButton(
                  icon: Icon(gameProvider.isPaused ? Icons.play_arrow : Icons.pause),
                  onPressed: gameProvider.isShowingFeedback ? null : () { // Disable if showing feedback
                    if (gameProvider.isPaused) {
                      gameProvider.resumeGame();
                    } else {
                      gameProvider.pauseGame();
                    }
                  },
                ),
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
          body: Stack( // Use a Stack to overlay pause screen
            children: [
              Padding(
                padding: const EdgeInsets.all(20.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    // Question Text
                    Card(
                      elevation: 6,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
                      margin: const EdgeInsets.only(bottom: 25),
                      child: Padding(
                        padding: const EdgeInsets.all(20.0),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Question ${gameProvider.currentQuestionIndex + 1}/${gameProvider.questions.length}',
                              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                color: Theme.of(context).colorScheme.primary,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const SizedBox(height: 10),
                            Text(
                              currentQuestion.question, // Ensure this matches your Question model field (question)
                              style: Theme.of(context).textTheme.headlineSmall?.copyWith(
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
                        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 1, // Single column for options
                          childAspectRatio: 4 / 1, // Adjust as needed
                          crossAxisSpacing: 15,
                          mainAxisSpacing: 15,
                        ),
                        itemCount: gameProvider.revealedOptions.isEmpty ? currentQuestion.options.length : displayedOptions.length,
                        itemBuilder: (context, index) {
                          final option = gameProvider.revealedOptions.isEmpty
                              ? currentQuestion.options[index]
                              : displayedOptions[index];

                          final bool isRemoved = gameProvider.revealedOptions.isNotEmpty && !displayedOptions.contains(option);

                          return _buildOptionButton(
                            context,
                            option,
                            currentQuestion.correctAnswer, // Pass correct answer
                            gameProvider.selectedAnswerForHighlight, // Pass selected answer for highlighting
                            gameProvider.isShowingFeedback, // Pass feedback state
                            // Only allow interaction if not "removed", not paused, and not showing feedback
                            (isRemoved || gameProvider.isPaused || gameProvider.isShowingFeedback) ? () {} : () => gameProvider.answerQuestion(option),
                            isRemoved: isRemoved,
                            isEnabled: !gameProvider.isPaused && !gameProvider.isShowingFeedback, // Disable button if paused or showing feedback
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
                          gameProvider.hasFiftyFifty ? 'Use 50/50 Power-up' : '50/50 Used',
                          style: const TextStyle(fontSize: 18),
                        ),
                        onPressed: (gameProvider.hasFiftyFifty &&
                                gameProvider.revealedOptions.isEmpty &&
                                !gameProvider.isPaused &&
                                !gameProvider.isShowingFeedback) // Disable if showing feedback
                            ? () => gameProvider.useFiftyFiftyPowerUp(context)
                            : null, // Disable if already used, options revealed, paused, or showing feedback
                        style: ElevatedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 16),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                          elevation: 5,
                          backgroundColor: (gameProvider.hasFiftyFifty && gameProvider.revealedOptions.isEmpty && !gameProvider.isPaused && !gameProvider.isShowingFeedback)
                              ? Theme.of(context).colorScheme.tertiary
                              : Theme.of(context).colorScheme.onSurface.withOpacity(0.3),
                          foregroundColor: (gameProvider.hasFiftyFifty && gameProvider.revealedOptions.isEmpty && !gameProvider.isPaused && !gameProvider.isShowingFeedback)
                              ? Theme.of(context).colorScheme.onTertiary
                              : Theme.of(context).colorScheme.onSurface.withOpacity(0.7),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              // Pause Overlay
              if (gameProvider.isPaused)
                Positioned.fill(
                  child: Container(
                    color: Colors.black54, // Semi-transparent overlay
                    child: Center(
                      child: Card(
                        margin: const EdgeInsets.all(40),
                        elevation: 10,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                        child: Padding(
                          padding: const EdgeInsets.all(30.0),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(Icons.pause_circle_filled, size: 80, color: Theme.of(context).colorScheme.primary),
                              const SizedBox(height: 20),
                              Text(
                                'Game Paused',
                                style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                                  fontWeight: FontWeight.bold,
                                  color: Theme.of(context).colorScheme.onSurface,
                                ),
                              ),
                              const SizedBox(height: 20),
                              ElevatedButton.icon(
                                icon: const Icon(Icons.play_arrow),
                                label: const Text('Resume Game', style: TextStyle(fontSize: 18)),
                                onPressed: () => gameProvider.resumeGame(),
                                style: ElevatedButton.styleFrom(
                                  padding: const EdgeInsets.symmetric(vertical: 15, horizontal: 30),
                                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                                ),
                              ),
                              const SizedBox(height: 10),
                              TextButton.icon(
                                icon: const Icon(Icons.home),
                                label: const Text('Exit to Home'),
                                onPressed: () {
                                  gameProvider.resetGame();
                                  Navigator.pushAndRemoveUntil(
                                    context,
                                    MaterialPageRoute(builder: (context) => const HomeScreen()),
                                        (Route<dynamic> route) => false,
                                  );
                                },
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildOptionButton(
    BuildContext context,
    String option,
    String correctAnswer,
    String? selectedAnswerForHighlight,
    bool isShowingFeedback,
    VoidCallback onPressed,
    {
    bool isRemoved = false,
    bool isEnabled = true,
  }) {
    Color? backgroundColor;
    Color? foregroundColor;
    TextDecoration textDecoration = TextDecoration.none;
    Color? textColor;

    // Determine colors based on feedback state first
    if (isShowingFeedback) {
      if (option == correctAnswer) {
        backgroundColor = Colors.green.shade700;
        foregroundColor = Colors.white;
        textColor = Colors.white;
      } else if (option == selectedAnswerForHighlight) {
        backgroundColor = Colors.red.shade700;
        foregroundColor = Colors.white;
        textColor = Colors.white;
      } else if (isRemoved) { // Dim removed options even when showing feedback
        backgroundColor = Theme.of(context).colorScheme.errorContainer.withOpacity(0.5);
        foregroundColor = Theme.of(context).colorScheme.onErrorContainer.withOpacity(0.7);
        textDecoration = TextDecoration.lineThrough;
        textColor = Theme.of(context).colorScheme.onErrorContainer.withOpacity(0.7);
      } else { // Dim other unselected options during feedback
        backgroundColor = Theme.of(context).colorScheme.secondaryContainer.withOpacity(0.3);
        foregroundColor = Theme.of(context).colorScheme.onSecondaryContainer.withOpacity(0.3);
        textColor = Theme.of(context).colorScheme.onSecondaryContainer.withOpacity(0.7);
      }
    } else { // Normal state
      if (isRemoved) {
        backgroundColor = Theme.of(context).colorScheme.errorContainer.withOpacity(0.5);
        foregroundColor = Theme.of(context).colorScheme.onErrorContainer.withOpacity(0.7);
        textDecoration = TextDecoration.lineThrough;
        textColor = Theme.of(context).colorScheme.onErrorContainer.withOpacity(0.7);
      } else {
        backgroundColor = Theme.of(context).colorScheme.secondaryContainer;
        foregroundColor = Theme.of(context).colorScheme.onSecondaryContainer;
      }
    }

    return ElevatedButton(
      // The onPressed is null if not enabled, making the button non-interactive.
      // But the styling is now determined by the feedback state.
      onPressed: isEnabled ? onPressed : null,
      style: ElevatedButton.styleFrom(
        padding: const EdgeInsets.symmetric(vertical: 18, horizontal: 20),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(10),
        ),
        elevation: 5,
        backgroundColor: backgroundColor,
        foregroundColor: foregroundColor,
        // Override disabled colors if feedback is showing to ensure custom colors apply
        disabledForegroundColor: isShowingFeedback
            ? (textColor ?? foregroundColor) // Use calculated color, otherwise fallback
            : Theme.of(context).colorScheme.onSurface.withOpacity(0.5),
        disabledBackgroundColor: isShowingFeedback
            ? backgroundColor // Use calculated color, otherwise fallback
            : Theme.of(context).colorScheme.onSurface.withOpacity(0.1),
      ),
      child: Text(
        option,
        textAlign: TextAlign.center,
        style: Theme.of(context).textTheme.titleMedium?.copyWith(
          fontWeight: FontWeight.w600,
          decoration: textDecoration,
          color: textColor ?? (isEnabled ? null : Theme.of(context).colorScheme.onSurface.withOpacity(0.7)),
        ),
      ),
    );
  }
}
