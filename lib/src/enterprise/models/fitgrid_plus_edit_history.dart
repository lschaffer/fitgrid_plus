import 'package:flutter/foundation.dart';

/// Category of edit recorded in [FitGridPlusEditHistory].
enum FitGridPlusHistoryActionType {
  /// A single inline cell update.
  cellUpdate,

  /// A row update committed in Row or Form editing mode.
  rowUpdate,

  /// A newly inserted row.
  rowInsert,

  /// A deleted row.
  rowDelete,
}

/// Immutable snapshot representing one undoable/redoable edit step.
@immutable
class FitGridPlusHistoryEntry {
  /// Kind of mutation recorded by this step.
  final FitGridPlusHistoryActionType type;

  /// Row index at the time the edit occurred.
  final int rowIndex;

  /// Optional column field name for single-cell updates.
  final String? field;

  /// Deep-copied row state prior to the mutation (`null` for inserts).
  final Map<String, dynamic>? beforeRow;

  /// Deep-copied row state after the mutation (`null` for deletes).
  final Map<String, dynamic>? afterRow;

  /// Timestamp when this edit was recorded.
  final DateTime timestamp;

  /// Human-readable description shown in logs or tooltips.
  final String description;

  /// Creates a [FitGridPlusHistoryEntry].
  const FitGridPlusHistoryEntry({
    required this.type,
    required this.rowIndex,
    this.field,
    this.beforeRow,
    this.afterRow,
    required this.timestamp,
    this.description = '',
  });
}

/// Undo/redo stack for cell edits, row updates, inserts, and deletes in [FitGridPlus].
class FitGridPlusEditHistory extends ChangeNotifier {
  /// Maximum number of steps retained in the undo stack.
  final int limit;

  final List<FitGridPlusHistoryEntry> _undo = [];
  final List<FitGridPlusHistoryEntry> _redo = [];

  /// Creates an edit history stack keeping up to [limit] undo steps.
  FitGridPlusEditHistory({this.limit = 100}) : assert(limit > 0);

  /// Whether at least one edit can be undone.
  bool get canUndo => _undo.isNotEmpty;

  /// Whether at least one undone edit can be redone.
  bool get canRedo => _redo.isNotEmpty;

  /// Number of entries currently on the undo stack.
  int get undoCount => _undo.length;

  /// Number of entries currently on the redo stack.
  int get redoCount => _redo.length;

  /// Unmodifiable view of the undo stack (oldest to newest).
  List<FitGridPlusHistoryEntry> get undoEntries => List.unmodifiable(_undo);

  /// Unmodifiable view of the redo stack (oldest to newest).
  List<FitGridPlusHistoryEntry> get redoEntries => List.unmodifiable(_redo);

  /// Pushes a new [entry] onto the undo stack and clears redo history.
  void record(FitGridPlusHistoryEntry entry) {
    _undo.add(entry);
    if (_undo.length > limit) {
      _undo.removeAt(0);
    }
    _redo.clear();
    notifyListeners();
  }

  /// Pops the most recent entry from the undo stack and moves it to redo.
  FitGridPlusHistoryEntry? takeUndo() {
    if (_undo.isEmpty) return null;
    final entry = _undo.removeLast();
    _redo.add(entry);
    notifyListeners();
    return entry;
  }

  /// Pops the most recent entry from the redo stack and moves it back to undo.
  FitGridPlusHistoryEntry? takeRedo() {
    if (_redo.isEmpty) return null;
    final entry = _redo.removeLast();
    _undo.add(entry);
    notifyListeners();
    return entry;
  }

  /// Clears both undo and redo stacks.
  void clear() {
    if (_undo.isEmpty && _redo.isEmpty) return;
    _undo.clear();
    _redo.clear();
    notifyListeners();
  }
}
