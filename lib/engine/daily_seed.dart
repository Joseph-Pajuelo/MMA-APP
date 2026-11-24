import 'dart:math';
import '../models/fighter.dart';

String getTodayKey([DateTime? date]) {
  final d = date ?? DateTime.now();
  final y = d.year.toString();
  final m = d.month.toString().padLeft(2, '0');
  final day = d.day.toString().padLeft(2, '0');
  return '$y-$m-$day';
}

/// Deterministic 32-bit FNV-1a hash so every player gets the same daily puzzle
/// without needing any backend server.
int hashString(String input) {
  var hash = 0x811c9dc5;
  for (var i = 0; i < input.length; i++) {
    hash ^= input.codeUnitAt(i);
    hash = (hash * 0x01000193) & 0xFFFFFFFF;
  }
  return hash & 0xFFFFFFFF;
}

Random createSeededRandom(int seed) => Random(seed);

Fighter getDailyFighter(
  List<Fighter> fighters,
  String gameSalt, {
  String? dateKey,
}) {
  if (fighters.isEmpty) {
    throw StateError('Fighter dataset is empty');
  }
  final key = dateKey ?? getTodayKey();
  final index = hashString('$gameSalt:$key') % fighters.length;
  return fighters[index];
}

int getDailyNumber([String? dateKey]) {
  final key = dateKey ?? getTodayKey();
  final parts = key.split('-').map(int.parse).toList();
  final current = DateTime.utc(parts[0], parts[1], parts[2]);
  final epoch = DateTime.utc(2026, 1, 1);
  final diff = current.difference(epoch).inDays + 1;
  return diff < 1 ? 1 : diff;
}
