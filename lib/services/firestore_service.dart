// lib/services/firestore_service.dart
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart'; // For debugPrint
import '../models/question.dart';
import '../models/player_score.dart';
import '../models/game_room.dart';
import 'auth_service.dart'; // To get the current user ID and display name

// Define a global appId for Firestore paths.
// In a real Canvas environment, __app_id would be provided.
// For local development, we use a default.
const String _canvasAppId = String.fromEnvironment('FLUTTER_APP_ID',
    defaultValue: 'football-trivia-app');

// Corrected Dart syntax for conditional assignment
final String appId =
    (const String.fromEnvironment('FLUTTER_APP_ID', defaultValue: ''))
            .isNotEmpty
        ? const String.fromEnvironment('FLUTTER_APP_ID')
        : _canvasAppId;

class FirestoreService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;
  final AuthService _authService = AuthService(); // Instance of AuthService

  // --- Question Management ---

  // Fetch a list of random questions, optionally filtered by category
  Future<List<Question>> fetchRandomQuestions(int count,
      {String? category}) async {
    try {
      Query<Map<String, dynamic>> query = _db.collection('questions');
      if (category != null && category.isNotEmpty && category != 'All') {
        query = query.where('category', isEqualTo: category);
      }

      QuerySnapshot snapshot = await query.get();
      List<Question> questions =
          snapshot.docs.map((doc) => Question.fromFirestore(doc)).toList();

      questions.shuffle(); // Randomize the questions
      return questions.take(count).toList(); // Take the required count
    } catch (e) {
      debugPrint('Error fetching questions: $e');
      return [];
    }
  }

  // Get a list of all distinct categories from questions
  Future<List<String>> fetchQuestionCategories() async {
    try {
      // This is a common way to get distinct values, though it can be inefficient for very large collections.
      // A more scalable approach might involve a separate 'categories' collection or Cloud Functions.
      QuerySnapshot snapshot = await _db.collection('questions').get();
      Set<String> categories = {};
      for (var doc in snapshot.docs) {
        final data = doc.data() as Map<String, dynamic>;
        if (data.containsKey('category') && data['category'] is String) {
          categories.add(data['category']);
        }
      }
      return [
        'All',
        ...categories.toList()..sort()
      ]; // Add 'All' option and sort
    } catch (e) {
      debugPrint('Error fetching categories: $e');
      return ['All'];
    }
  }

  // --- Score Management ---

  // Save a player's score
  Future<void> savePlayerScore(int score) async {
    try {
      final userId = _authService.getCurrentUserId();
      final displayName = _authService.getDisplayName();
      if (userId == null) {
        debugPrint('User not authenticated, cannot save score.');
        return;
      }

      // Firestore path for private user scores: /artifacts/{appId}/users/{userId}/scores/{documentId}
      await _db
          .collection('artifacts')
          .doc(appId)
          .collection('users')
          .doc(userId)
          .collection('scores')
          .add({
        'userId': userId,
        'displayName': displayName ?? 'Anonymous',
        'score': score,
        'timestamp': FieldValue.serverTimestamp(),
      });
      debugPrint('Score saved for user $displayName ($userId): $score');
    } catch (e) {
      debugPrint('Error saving score: $e');
    }
  }

  // Get global leaderboard scores (top N)
  Future<List<PlayerScore>> getLeaderboard(int limit) async {
    try {
      List<PlayerScore> allScores = [];

      // Fetch scores from all users' private collections within the specific appId
      final usersSnapshot = await _db
          .collection('artifacts')
          .doc(appId)
          .collection('users')
          .get();

      for (var userDoc in usersSnapshot.docs) {
        final userId = userDoc.id;
        final userScoresSnapshot = await _db
            .collection('artifacts')
            .doc(appId)
            .collection('users')
            .doc(userId)
            .collection('scores')
            .orderBy('score', descending: true)
            .limit(1) // Get the highest score for this user
            .get();

        if (userScoresSnapshot.docs.isNotEmpty) {
          allScores
              .add(PlayerScore.fromFirestore(userScoresSnapshot.docs.first));
        }
      }

      // Sort globally by score and take the top N
      allScores.sort((a, b) => b.score.compareTo(a.score));
      return allScores.take(limit).toList();
    } catch (e) {
      debugPrint('Error getting leaderboard: $e');
      return [];
    }
  }

  // --- Multiplayer Room Management ---

  // Create a new multiplayer room
  Future<String?> createGameRoom(
      String hostUserId, String hostDisplayName) async {
    try {
      DocumentReference docRef = await _db.collection('multiplayer_rooms').add({
        'players': [hostUserId], // Host is the first player
        'playerDisplayNames': {
          hostUserId: hostDisplayName
        }, // Store display names
        'currentQuestionIndex': 0,
        'scores': {hostUserId: 0},
        'startTime': FieldValue.serverTimestamp(),
        'state': 'waiting', // waiting, playing, finished
        'lastActivity': FieldValue.serverTimestamp(),
        'questions': [], // Will be populated when game starts
      });
      debugPrint('Game room created: ${docRef.id}');
      return docRef.id;
    } catch (e) {
      debugPrint('Error creating game room: $e');
      return null;
    }
  }

  // Join an existing multiplayer room
  Future<bool> joinGameRoom(
      String roomId, String userId, String displayName) async {
    try {
      DocumentReference roomRef =
          _db.collection('multiplayer_rooms').doc(roomId);
      return await _db.runTransaction((transaction) async {
        DocumentSnapshot snapshot = await transaction.get(roomRef);

        if (!snapshot.exists) {
          debugPrint('Room does not exist.');
          return false;
        }

        GameRoom room = GameRoom.fromFirestore(snapshot);
        if (room.players.length >= 2) {
          // Max 2 players for a duel
          debugPrint('Room is full.');
          return false;
        }
        if (room.state != 'waiting') {
          debugPrint('Game already started or finished.');
          return false;
        }

        if (!room.players.contains(userId)) {
          List<String> updatedPlayers = List.from(room.players)..add(userId);
          Map<String, int> updatedScores = Map.from(room.scores)
            ..addAll({userId: 0});
          Map<String, String> updatedDisplayNames =
              Map.from(room.playerDisplayNames)..addAll({userId: displayName});

          transaction.update(roomRef, {
            'players': updatedPlayers,
            'playerDisplayNames': updatedDisplayNames,
            'scores': updatedScores,
            'lastActivity': FieldValue.serverTimestamp(),
          });
          debugPrint('User $displayName ($userId) joined room $roomId');
        }
        return true;
      });
    } catch (e) {
      debugPrint('Error joining game room: $e');
      return false;
    }
  }

  // Start the game in a multiplayer room
  Future<void> startGameRoom(String roomId, List<Question> questions) async {
    try {
      List<Map<String, dynamic>> questionData =
          questions.map((q) => q.toFirestore()).toList();
      await _db.collection('multiplayer_rooms').doc(roomId).update({
        'state': 'playing',
        'startTime': FieldValue.serverTimestamp(),
        'questions': questionData,
        'currentQuestionIndex': 0,
        'lastActivity': FieldValue.serverTimestamp(),
      });
      debugPrint('Game room $roomId started.');
    } catch (e) {
      debugPrint('Error starting game room: $e');
    }
  }

  // Update game state for a multiplayer room (e.g., next question, score update)
  Future<void> updateGameRoomState({
    required String roomId,
    int? currentQuestionIndex,
    Map<String, int>? scores,
    String? state,
  }) async {
    try {
      Map<String, dynamic> updateData = {
        'lastActivity': FieldValue.serverTimestamp()
      };
      if (currentQuestionIndex != null) {
        updateData['currentQuestionIndex'] = currentQuestionIndex;
      }
      if (scores != null) {
        // Only update the score for the current user
        final userId = _authService.getCurrentUserId();
        if (userId != null && scores.containsKey(userId)) {
          updateData['scores.$userId'] = scores[userId];
        }
      }
      if (state != null) {
        updateData['state'] = state;
      }

      await _db.collection('multiplayer_rooms').doc(roomId).update(updateData);
    } catch (e) {
      debugPrint('Error updating game room state: $e');
    }
  }

  // Listen to changes in a multiplayer room
  Stream<GameRoom?> streamGameRoom(String roomId) {
    return _db
        .collection('multiplayer_rooms')
        .doc(roomId)
        .snapshots()
        .map((snapshot) {
      if (snapshot.exists) {
        return GameRoom.fromFirestore(snapshot);
      }
      return null;
    });
  }

  // Delete a game room
  Future<void> deleteGameRoom(String roomId) async {
    try {
      await _db.collection('multiplayer_rooms').doc(roomId).delete();
      debugPrint('Game room $roomId deleted.');
    } catch (e) {
      debugPrint('Error deleting game room: $e');
    }
  }
}
