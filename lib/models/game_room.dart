// lib/models/game_room.dart
import 'package:cloud_firestore/cloud_firestore.dart';
import 'question.dart';

class GameRoom {
  final String id;
  final List<String> players;
  final String hostId; // This is the host's User ID
  final Map<String, String> playerDisplayNames; // Added player display names
  final int currentQuestionIndex;
  final Map<String, int> scores; // {userId: score}
  final DateTime? startTime;
  final String state; // 'waiting', 'playing', 'finished'
  final DateTime? lastActivity;
  final List<Question> questions; // Questions for this specific game

  GameRoom({
    required this.id,
    required this.players,
    required this.hostId, // Make sure hostId is required in the constructor
    required this.playerDisplayNames,
    required this.currentQuestionIndex,
    required this.scores,
    this.startTime,
    required this.state,
    this.lastActivity,
    required this.questions,
  });

  factory GameRoom.fromFirestore(DocumentSnapshot doc) {
    Map<String, dynamic> data = doc.data() as Map<String, dynamic>;
    return GameRoom(
      id: doc.id,
       hostId: data['hostId'] ?? '', // Default to empty string if hostId is missing
      players: List<String>.from(data['players'] ?? []),
      playerDisplayNames: Map<String, String>.from(
          data['playerDisplayNames'] ?? {}), // Retrieve display names
      currentQuestionIndex: data['currentQuestionIndex'] ?? 0,
      scores: Map<String, int>.from(data['scores'] ?? {}),
      startTime: (data['startTime'] as Timestamp?)?.toDate(),
      state: data['state'] ?? 'waiting',
      lastActivity: (data['lastActivity'] as Timestamp?)?.toDate(),
      questions: (data['questions'] as List<dynamic>?)
              ?.map((qMap) => Question.fromMap(
                  qMap, 'multiplayer-q')) // Provide a dummy ID as it's embedded
              .toList() ??
          [],
    );
  }

  @override
  String toString() {
    return 'GameRoom(id: $id, players: $players, displayNames: $playerDisplayNames, state: $state, currentQuestionIndex: $currentQuestionIndex, scores: $scores)';
  }
}
