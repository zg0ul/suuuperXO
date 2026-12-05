import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:suuuperxo/features/game/data/repositories/game_repository.dart';
import 'package:suuuperxo/features/game/domain/models/game_state.dart';

part 'game_controller.g.dart';

@riverpod
class GameController extends _$GameController {
  final List<({int boardIdx, int cellIdx})> _moveHistory = [];

  @override
  GameState build() {
    return GameState.initial();
  }

  void startGame({GameMode mode = GameMode.classic}) {
    _moveHistory.clear();
    state = GameState.initial().copyWith(mode: mode);
  }

  void makeMove(int boardIndex, int cellIndex) {
    final repo = ref.read(gameRepositoryProvider);
    if (!repo.isValidMove(state, boardIndex, cellIndex)) return;
    _moveHistory.add((boardIdx: boardIndex, cellIdx: cellIndex));
    state = repo.makeMove(state, boardIndex, cellIndex);
  }

  void undoMove() {
    if (_moveHistory.isEmpty) return;
    _moveHistory.removeLast();
    final repo = ref.read(gameRepositoryProvider);
    var g = GameState.initial().copyWith(mode: state.mode);
    for (final m in _moveHistory) {
      g = repo.makeMove(g, m.boardIdx, m.cellIdx);
    }
    state = g;
  }

  void resetGame() {
    _moveHistory.clear();
    state = GameState.initial().copyWith(mode: state.mode);
  }

  bool get canUndo => _moveHistory.isNotEmpty;

  ({int boardIdx, int cellIdx})? get lastMove => canUndo ? _moveHistory.last : null;
}
