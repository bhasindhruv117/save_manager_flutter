import 'package:save_manager/save_manager.dart';

/// Example SaveModule for player data
/// Similar to the Unity example but adapted for Flutter
class PlayerDataModule extends SaveModule {
  @override
  String get saveId => 'PlayerData';

  @override
  List<String> get dependencies => ['GameSettings']; // Optional dependencies

  @override
  int get savePriority => 10;

  @override
  int get loadPriority => 10;

  // Player data properties
  String playerName = '';
  int score = 0;
  int level = 1;
  double positionX = 0.0;
  double positionY = 0.0;
  List<String> unlockedAchievements = [];
  Map<String, dynamic> gameSettings = {};

  // Constructor
  PlayerDataModule({
    this.playerName = 'Player',
    this.score = 0,
    this.level = 1,
    this.positionX = 0.0,
    this.positionY = 0.0,
    List<String>? achievements,
    Map<String, dynamic>? settings,
  }) {
    unlockedAchievements = achievements ?? [];
    gameSettings = settings ?? {};
  }

  @override
  Future<void> onBeforeSave() async {
    print('Preparing to save player data...');
    // You could perform validation or cleanup here
  }

  @override
  Future<void> onAfterLoad() async {
    print('Player data loaded! Welcome back, $playerName!');
    // You could trigger UI updates or other post-load actions here
  }

  @override
  Future<void> onSaveError(dynamic error) async {
    print('Failed to save player data: $error');
    // Handle save errors (e.g., show user notification)
  }

  @override
  Future<void> onLoadError(dynamic error) async {
    print('Failed to load player data: $error');
    // Handle load errors (e.g., reset to defaults)
    _resetToDefaults();
  }

  @override
  Map<String, dynamic> toJson() {
    return {
      'playerName': playerName,
      'score': score,
      'level': level,
      'positionX': positionX,
      'positionY': positionY,
      'unlockedAchievements': unlockedAchievements,
      'gameSettings': gameSettings,
      'lastSaved': DateTime.now().toIso8601String(),
    };
  }

  @override
  void fromJson(Map<String, dynamic> json) {
    playerName = json['playerName'] ?? 'Player';
    score = json['score'] ?? 0;
    level = json['level'] ?? 1;
    positionX = (json['positionX'] ?? 0.0).toDouble();
    positionY = (json['positionY'] ?? 0.0).toDouble();
    unlockedAchievements = List<String>.from(json['unlockedAchievements'] ?? []);
    gameSettings = Map<String, dynamic>.from(json['gameSettings'] ?? {});
  }

  // Helper methods
  void updateScore(int newScore) {
    if (newScore != score) {
      score = newScore;
      markDirty(); // Mark for saving
    }
  }

  void updatePosition(double x, double y) {
    if (x != positionX || y != positionY) {
      positionX = x;
      positionY = y;
      markDirty(); // Mark for saving
    }
  }

  void unlockAchievement(String achievementId) {
    if (!unlockedAchievements.contains(achievementId)) {
      unlockedAchievements.add(achievementId);
      markDirty(); // Mark for saving
    }
  }

  void _resetToDefaults() {
    playerName = 'Player';
    score = 0;
    level = 1;
    positionX = 0.0;
    positionY = 0.0;
    unlockedAchievements.clear();
    gameSettings.clear();
    markDirty();
  }
}
