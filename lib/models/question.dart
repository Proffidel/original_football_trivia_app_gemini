// lib/models/question.dart
import 'package:cloud_firestore/cloud_firestore.dart';

class Question {
  final String id;
  final String question;
  final List<String> options;
  final String correctAnswer;
  final String category;

  Question({
    required this.id,
    required this.question,
    required this.options,
    required this.correctAnswer,
    required this.category,
  });

  // Factory constructor to create a Question from a Firestore document
  factory Question.fromFirestore(DocumentSnapshot doc) {
    Map data = doc.data() as Map<String, dynamic>;
    return Question(
      id: doc.id,
      question: data['question'] ?? '',
      options: List<String>.from(data['options'] ?? []),
      correctAnswer: data['correctAnswer'] ?? '',
      category: data['category'] ?? '',
    );
  }

  // Factory constructor to create a Question from a map (useful for multiplayer room questions)
  factory Question.fromMap(Map<String, dynamic> data, String id) {
    return Question(
      id: id,
      question: data['question'] ?? '',
      options: List<String>.from(data['options'] ?? []),
      correctAnswer: data['correctAnswer'] ?? '',
      category: data['category'] ?? '',
    );
  }

  // Convert Question to a Map for Firestore (e.g., when storing in game room)
  Map<String, dynamic> toFirestore() {
    return {
      'question': question,
      'options': options,
      'correctAnswer': correctAnswer,
      'category': category,
    };
  }

  @override
  String toString() {
    return 'Question(id: $id, question: $question, correctAnswer: $correctAnswer, category: $category)';
  }
}
