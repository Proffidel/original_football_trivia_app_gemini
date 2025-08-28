// lib/providers/game_provider.dart
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:audioplayers/audioplayers.dart';
import '../models/question.dart';
import '../services/firestore_service.dart';
import '../services/auth_service.dart';
import '../models/game_room.dart';
import 'package:uuid/uuid.dart'; // For generating unique IDs

class GameProvider with ChangeNotifier {
  final FirestoreService _firestoreService = FirestoreService();
  final AuthService _authService = AuthService();
  final AudioPlayer _audioPlayer = AudioPlayer(); // Use one player instance
  final Uuid _uuid = Uuid();

  List<Question> _questions = [];
  int _currentQuestionIndex = 0;
  int _score = 0;
  Timer? _questionTimer;
  int _timeRemaining = 15; // 15 seconds per question
  bool _soundEnabled = true;
  String? _multiplayerRoomId;
  GameRoom? _currentGameRoom;
  StreamSubscription<GameRoom?>? _roomSubscription;
  String? _selectedCategory; // For single-player category
  List<String> _availableCategories = [];

  // Power-up state
  bool _hasFiftyFifty = true; // Example power-up
  List<String> _revealedOptions = []; // For 50/50 power-up

  // New: Pause/Resume state
  bool _isPaused = false;

  // New: State for answer highlighting
  String? _selectedAnswerForHighlight;
  bool _isShowingFeedback = false;


  List<Question> get questions => _questions;
  int get currentQuestionIndex => _currentQuestionIndex;
  int get score => _score;
  int get timeRemaining => _timeRemaining;
  bool get soundEnabled => _soundEnabled;
  String? get multiplayerRoomId => _multiplayerRoomId;
  GameRoom? get currentGameRoom => _currentGameRoom;
  String? get currentUserId => _authService.getCurrentUserId();
  String? get currentUserDisplayName => _authService.getDisplayName();
  String? get selectedCategory => _selectedCategory;
  List<String> get availableCategories => _availableCategories;
  bool get hasFiftyFifty => _hasFiftyFifty;
  List<String> get revealedOptions => _revealedOptions;
  bool get isPaused => _isPaused; // New getter for pause state
  String? get selectedAnswerForHighlight => _selectedAnswerForHighlight;
  bool get isShowingFeedback => _isShowingFeedback;


  GameProvider() {
    _loadAvailableCategories();
    // Ensure the audio player is ready (optional, but good practice)
    _audioPlayer.setReleaseMode(ReleaseMode.stop);
  }

  // Load available categories when provider is created
  Future<void> _loadAvailableCategories() async {
    _availableCategories = await _firestoreService.fetchQuestionCategories();
    _selectedCategory =
        _availableCategories.isNotEmpty ? _availableCategories.first : 'All';
    notifyListeners();
  }

  // Set selected category for single-player
  void setSelectedCategory(String? category) {
    _selectedCategory = category;
    notifyListeners();
  }

  // Initialize game for single player
  Future<void> initializeSinglePlayerGame() async {
    _revealedOptions = []; // Reset power-up state
    _hasFiftyFifty = true; // Reset power-up for new game
    _isPaused = false; // Ensure game is not paused on start
    _selectedAnswerForHighlight = null; // Reset highlighting state
    _isShowingFeedback = false; // Reset highlighting state


    _questions = await _firestoreService.fetchRandomQuestions(
      15, // Fetch 15 questions for a round (example)
      category: _selectedCategory == 'All' ? null : _selectedCategory,
    );
    _currentQuestionIndex = 0;
    _score = 0;
    _multiplayerRoomId = null; // Ensure no multiplayer room is active
    _stopTimer();
    _startQuestionTimer();
    notifyListeners();
  }

  // Initialize game for multiplayer (as host)
  Future<String?> createMultiplayerRoom(BuildContext context) async {
    final userId = _authService.getCurrentUserId();
    final displayName = _authService.getDisplayName();
    if (userId == null || displayName == null) {
      _showSnackBar(context, 'User not authenticated or display name missing.',
          isError: true);
      return null;
    }
    String? roomId =
        await _firestoreService.createGameRoom(userId, displayName);
    if (roomId != null) {
      _multiplayerRoomId = roomId;
      _listenToRoomChanges(roomId, context);
      notifyListeners();
    } else {
      _showSnackBar(context, 'Failed to create room.', isError: true);
    }
    return roomId;
  }

  // Join a multiplayer room
  Future<bool> joinMultiplayerRoom(BuildContext context, String roomId) async {
    final userId = _authService.getCurrentUserId();
    final displayName = _authService.getDisplayName();
    if (userId == null || displayName == null) {
      _showSnackBar(context, 'User not authenticated or display name missing.',
          isError: true);
      return false;
    }
    bool success =
        await _firestoreService.joinGameRoom(roomId, userId, displayName);
    if (success) {
      _multiplayerRoomId = roomId;
      _listenToRoomChanges(roomId, context);
      notifyListeners();
    } else {
      _showSnackBar(
          context, 'Failed to join room. It might be full or non-existent.',
          isError: true);
    }
    return success;
  }

  // Start multiplayer game (only host can do this)
  Future<void> startMultiplayerGame(BuildContext context) async {
    if (_multiplayerRoomId == null) {
      _showSnackBar(context, 'No multiplayer room active.', isError: true);
      return;
    }
    // Only the host populates questions and starts the game
    if (currentUserId == _currentGameRoom?.hostId) { // Check if current user is host
      _questions = await _firestoreService.fetchRandomQuestions(15); // Fetch 15 for multiplayer
      await _firestoreService.startGameRoom(_multiplayerRoomId!, _questions);
      _showSnackBar(context, 'Game started!');
    } else {
      _showSnackBar(context, 'Only the host can start the game.',
          isError: true);
    }
    notifyListeners();
  }

  // Listen to changes in the game room
  void _listenToRoomChanges(String roomId, BuildContext context) {
    _roomSubscription?.cancel(); // Cancel any existing subscription
    _roomSubscription = _firestoreService.streamGameRoom(roomId).listen((room) {
      if (room != null) {
        _currentGameRoom = room;

        // Sync local game state with room state
        _currentQuestionIndex = room.currentQuestionIndex;
        _score = room.scores[currentUserId] ?? 0;
        _questions =
            room.questions; // Update questions if they were just set by host

        if (room.state == 'playing' && _questionTimer == null && !_isPaused) {
          _startQuestionTimer(); // Start timer if game is playing and not paused
          _showSnackBar(context, 'Multiplayer game is now playing!');
        } else if (room.state == 'finished' && _questionTimer != null) {
          _stopTimer();
          _showSnackBar(context, 'Multiplayer game finished!');
          // Navigation to result screen is handled in the UI based on `room.state`
        }
        notifyListeners();
      } else {
        // Room might have been deleted (e.g., host left)
        if (_multiplayerRoomId == roomId) {
          // If it was our room
          _showSnackBar(context, 'Multiplayer room was closed by host.',
              isError: true);
          resetGame(); // Reset local state
          // Optionally navigate back to lobby/home
          // Navigator.of(context).popUntil((route) => route.isFirst);
        }
      }
    }, onError: (error) {
      _showSnackBar(context, 'Error listening to room: $error', isError: true);
      debugPrint('Stream error: $error');
    });
  }

  // Dispose of room subscription when no longer needed
  @override
  void dispose() {
    _roomSubscription?.cancel();
    _stopTimer();
    _audioPlayer.dispose();
    super.dispose();
  }

  void _startQuestionTimer() {
    if (_isPaused) return; // Do not start timer if paused
    _stopTimer(); // Ensure any previous timer is stopped
    _timeRemaining = 15;
    _revealedOptions = []; // Reset revealed options for new question
    _selectedAnswerForHighlight = null; // Reset highlighting state
    _isShowingFeedback = false; // Reset highlighting state

    _questionTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (_timeRemaining > 0) {
        _timeRemaining--;
        notifyListeners();
      } else {
        _playBeepSound();
        _moveToNextQuestion();
      }
    });
  }

  void _stopTimer() {
    _questionTimer?.cancel();
    _questionTimer = null;
  }

  // New: Pause the game timer
  void pauseGame() {
    if (_questionTimer != null && _questionTimer!.isActive) {
      _stopTimer();
      _isPaused = true;
      notifyListeners();
      debugPrint('Game paused.');
    }
  }

  // New: Resume the game timer
  void resumeGame() {
    if (_isPaused) {
      _isPaused = false;
      _startQuestionTimer(); // Restart the timer
      notifyListeners();
      debugPrint('Game resumed.');
    }
  }


  Future<void> answerQuestion(String selectedAnswer) async { // Make it async
    if (_questions.isEmpty || _currentQuestionIndex >= _questions.length || _isPaused || _isShowingFeedback) {
      return; // Cannot answer if game is paused or feedback is showing
    }

    _stopTimer(); // Stop timer immediately after answer for feedback
    _playBeepSound(); // Play sound on answer

    _selectedAnswerForHighlight = selectedAnswer;
    _isShowingFeedback = true;
    notifyListeners(); // Notify listeners to show highlighting

    // Wait for a short duration to display the feedback
    await Future.delayed(const Duration(seconds: 1)); // 1-second delay

    final currentQuestion = _questions[_currentQuestionIndex];
    if (selectedAnswer == currentQuestion.correctAnswer) {
      _score += 10; // Award points for correct answer
    }

    // Update score in Firestore for multiplayer
    if (_multiplayerRoomId != null && currentUserId != null) {
      _firestoreService.updateGameRoomState(
        roomId: _multiplayerRoomId!,
        scores: {currentUserId!: _score},
      );
    }
    _moveToNextQuestion();
  }

  void _moveToNextQuestion() {
    _stopTimer();
    _revealedOptions = []; // Reset 50/50 options for new question
    _selectedAnswerForHighlight = null; // Reset highlighting state
    _isShowingFeedback = false; // Reset highlighting state


    if (_currentQuestionIndex < _questions.length - 1) {
      _currentQuestionIndex++;
      // Reset timer for next question, but only start if not paused
      if (!_isPaused) {
        _timeRemaining = 15;
        _startQuestionTimer();
      }
      // If multiplayer, only the host should advance the question index in Firestore
      if (_multiplayerRoomId != null &&
          currentUserId == _currentGameRoom?.hostId) { // Check host ID
        _firestoreService.updateGameRoomState(
          roomId: _multiplayerRoomId!,
          currentQuestionIndex: _currentQuestionIndex,
        );
      }
    } else {
      // Game over - increment index past the last question to trigger navigation in UI
      _currentQuestionIndex++; // THIS IS THE KEY CHANGE
      _stopTimer();
      _saveScore(); // Save score for single-player or multiplayer (final score)
      if (_multiplayerRoomId != null) {
        // If multiplayer, mark game as finished in Firestore
        _firestoreService.updateGameRoomState(
          roomId: _multiplayerRoomId!,
          state: 'finished',
          scores: {
            currentUserId!: _score
          }, // Ensure final score is pushed by current user
        );
      }
    }
    notifyListeners();
  }

  Future<void> _saveScore() async {
    await _firestoreService.savePlayerScore(_score);
    debugPrint('Score saved: $_score');
  }

  // Toggle sound on/off
  void toggleSound() {
    _soundEnabled = !_soundEnabled;
    notifyListeners();
  }

  // Play a short beeping sound
  Future<void> _playBeepSound() async {
    if (_soundEnabled) {
      try {
        await _audioPlayer.play(AssetSource('sounds/beep.mp3'));
      } catch (e) {
        debugPrint(
            'Could not play sound: $e. Ensure beep.mp3 is in assets/sounds and pubspec.yaml is updated.');
      }
    }
  }

  // Reset game state
  void resetGame() {
    _questions = [];
    _currentQuestionIndex = 0;
    _score = 0;
    _stopTimer();
    _timeRemaining = 15;
    _multiplayerRoomId = null;
    _currentGameRoom = null;
    _roomSubscription?.cancel();
    _revealedOptions = [];
    _hasFiftyFifty = true; // Reset power-up
    _isPaused = false; // Ensure pause state is reset
    _selectedAnswerForHighlight = null; // Reset highlighting state
    _isShowingFeedback = false; // Reset highlighting state
    notifyListeners();
  }

  // Get score for a specific player in multiplayer
  int getPlayerScore(String userId) {
    return _currentGameRoom?.scores[userId] ?? 0;
  }

  // Get display name for a specific player in multiplayer
  String getPlayerDisplayName(String userId) {
    return _currentGameRoom?.playerDisplayNames[userId] ?? 'Unknown Player';
  }

  // Get winner for multiplayer
  String? getMultiplayerWinner() {
    if (_currentGameRoom == null ||
        _currentGameRoom!.state != 'finished' ||
        _currentGameRoom!.players.length < 2) {
      return null;
    }
    String? winnerId;
    int maxScore = -1;
    bool isTie = false;

    _currentGameRoom!.scores.forEach((userId, score) {
      if (score > maxScore) {
        maxScore = score;
        winnerId = userId;
        isTie = false;
      } else if (score == maxScore && winnerId != null && userId != winnerId) {
        isTie = true; // Found another player with the same max score
      }
    });

    if (isTie) return 'Tie';
    return winnerId; // Return winner's ID
  }

  // --- Power-up Logic ---
  void useFiftyFiftyPowerUp(BuildContext context) {
    if (_hasFiftyFifty &&
        _questions.isNotEmpty &&
        _currentQuestionIndex < _questions.length &&
        !_isPaused && !_isShowingFeedback) { // Cannot use if paused or showing feedback
      final currentQuestion = _questions[_currentQuestionIndex];
      final List<String> incorrectOptions = currentQuestion.options
          .where((option) => option != currentQuestion.correctAnswer)
          .toList();

      if (incorrectOptions.length >= 2) {
        incorrectOptions.shuffle();
        _revealedOptions = [
          currentQuestion.correctAnswer,
          incorrectOptions.first, // Keep one incorrect option
        ];
        _hasFiftyFifty = false;
        _showSnackBar(context, '50/50 used! Two incorrect options removed.');
        notifyListeners();
      } else {
        _showSnackBar(context, '50/50 cannot be used with only two options.',
            isError: true);
      }
    } else if (!_hasFiftyFifty) {
      _showSnackBar(context, 'You have already used your 50/50 power-up.',
          isError: true);
    } else if (_isPaused) {
      _showSnackBar(context, 'Cannot use power-up while game is paused.', isError: true);
    } else if (_isShowingFeedback) {
      _showSnackBar(context, 'Cannot use power-up while showing answer feedback.', isError: true);
    }
  }

  // Helper to show SnackBar messages
  void _showSnackBar(BuildContext context, String message,
      {bool isError = false}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: isError
            ? Theme.of(context).colorScheme.error
            : Theme.of(context).colorScheme.primary,
        duration: const Duration(seconds: 2),
      ),
    );
  }
}
