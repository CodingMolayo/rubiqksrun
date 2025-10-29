// === lib/services/opponent_controller.dart ===
abstract class OpponentController {
  void start(String difficulty);
  void stop();
  void onPlayerMove(int row, int col);
}
