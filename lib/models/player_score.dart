// lib/models/player_score.dart
import 'package:cloud_firestore/cloud_firestore.dart';

class PlayerScore {
  final String id;
  final String userId;
  final String displayName; // Added display name
  final int score;
  final DateTime timestamp;

  PlayerScore({
    required this.id,
    required this.userId,
    required this.displayName,
    required this.score,
    required this.timestamp,
  });

  // Factory constructor to create a PlayerScore from a Firestore document
  factory PlayerScore.fromFirestore(DocumentSnapshot doc) {
    Map data = doc.data() as Map<String, dynamic>;
    return PlayerScore(
      id: doc.id,
      userId: data['userId'] ?? 'unknown',
      displayName: data['displayName'] ?? 'Anonymous', // Retrieve display name
      score: data['score'] ?? 0,
      timestamp: (data['timestamp'] as Timestamp).toDate(),
    );
  }

  @override
  String toString() {
    return 'PlayerScore(id: $id, userId: $userId, displayName: $displayName, score: $score, timestamp: $timestamp)';
  }
}
