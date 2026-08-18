import 'package:flutter/material.dart';
import 'package:hive/hive.dart';

part 'expense_category.g.dart';

/// Hive type id: 1
@HiveType(typeId: 1)
enum ExpenseCategory {
  @HiveField(0)
  food,

  @HiveField(1)
  transport,

  @HiveField(2)
  shopping,

  @HiveField(3)
  entertainment,

  @HiveField(4)
  health,

  @HiveField(5)
  education,

  @HiveField(6)
  utilities,

  @HiveField(7)
  travel,

  @HiveField(8)
  other,
}

extension ExpenseCategoryExtension on ExpenseCategory {
  String get label {
    switch (this) {
      case ExpenseCategory.food:
        return 'Food & Dining';
      case ExpenseCategory.transport:
        return 'Transport';
      case ExpenseCategory.shopping:
        return 'Shopping';
      case ExpenseCategory.entertainment:
        return 'Entertainment';
      case ExpenseCategory.health:
        return 'Health & Medical';
      case ExpenseCategory.education:
        return 'Education';
      case ExpenseCategory.utilities:
        return 'Utilities & Bills';
      case ExpenseCategory.travel:
        return 'Travel';
      case ExpenseCategory.other:
        return 'Other';
    }
  }

  IconData get icon {
    switch (this) {
      case ExpenseCategory.food:
        return Icons.restaurant_rounded;
      case ExpenseCategory.transport:
        return Icons.directions_car_rounded;
      case ExpenseCategory.shopping:
        return Icons.shopping_bag_rounded;
      case ExpenseCategory.entertainment:
        return Icons.movie_rounded;
      case ExpenseCategory.health:
        return Icons.local_hospital_rounded;
      case ExpenseCategory.education:
        return Icons.school_rounded;
      case ExpenseCategory.utilities:
        return Icons.bolt_rounded;
      case ExpenseCategory.travel:
        return Icons.flight_rounded;
      case ExpenseCategory.other:
        return Icons.category_rounded;
    }
  }

  Color get color {
    switch (this) {
      case ExpenseCategory.food:
        return const Color(0xFFFF6B6B);
      case ExpenseCategory.transport:
        return const Color(0xFF4ECDC4);
      case ExpenseCategory.shopping:
        return const Color(0xFFFFBE0B);
      case ExpenseCategory.entertainment:
        return const Color(0xFF9B5DE5);
      case ExpenseCategory.health:
        return const Color(0xFF00BBF9);
      case ExpenseCategory.education:
        return const Color(0xFF06D6A0);
      case ExpenseCategory.utilities:
        return const Color(0xFFFF9F1C);
      case ExpenseCategory.travel:
        return const Color(0xFF3A86FF);
      case ExpenseCategory.other:
        return const Color(0xFF8D99AE);
    }
  }
}
