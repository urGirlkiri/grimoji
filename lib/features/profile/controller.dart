import 'package:grimoji/config/constants.dart';
import 'package:grimoji/features/profile/models/profile_data.dart';
import 'package:grimoji/features/profile/persistance/persistence.dart';
import 'package:logging/logging.dart';
import 'package:material_ui/material_ui.dart';

class ProfileController extends ChangeNotifier {
  final ProfilePersistence _persistence;
  final void Function(DateTime nextClaimTime)? _onDailyClaim;
  final Logger _log = Logger('ProfileController');
  static const int _maxCauldrons = 5;
  static const Duration _regenDuration = Duration(hours: 1);
  int _profileVersion = 0;
  ProfileData? _profile;

  ProfileController({
    required ProfilePersistence persistence,
    void Function(DateTime nextClaimTime)? onDailyClaim,
  }) : _persistence = persistence,
       _onDailyClaim = onDailyClaim;

  Future<void> load() async {
    _log.info('Loading data...');
    _profile = await _persistence.loadProfile();

    if (_profile != null &&
        _profile!.isFirstTime &&
        _profile!.inventory.isEmpty) {
      _profile!.inventory = {'crystal_ball': 3};
    }

    _log.info('Loaded Profile\n$_profile');
    await _save();
  }

  int get profileVersion => _profileVersion;
  String get avatar => _profile?.avatar ?? 'cyber_goth';
  String get displayName {
    final custom = _profile?.customName ?? '';
    if (custom.isNotEmpty) return custom;
    return defaultNameFromAvatar(avatar);
  }

  bool get hasCustomName => (_profile?.customName ?? '').isNotEmpty;

  static String defaultNameFromAvatar(String avatar) {
    return avatar
        .split('_')
        .map((word) => '${word[0].toUpperCase()}${word.substring(1)}')
        .join(' ');
  }

  int get cauldrons => _profile?.cauldrons ?? 5;
  int get dices => _profile?.dices ?? 0;
  int get currency => _profile?.dices ?? 0;
  bool get isFirstTime => _profile?.isFirstTime ?? true;
  bool get hasInsightAutoEquipped => _profile?.hasInsightAutoEquipped ?? false;
  bool get isLoaded => _profile != null;
  int get cauldronBestScore => _profile?.cauldronBestScore ?? 0;

  void recordCauldronScore(int value) {
    if (_profile != null && value > _profile!.cauldronBestScore) {
      _profile!.cauldronBestScore = value;
      _save();
    }
  }

  void setAvatar(String avatar) {
    if (_profile != null && availableAvatars.contains(avatar)) {
      _profile!.avatar = avatar;
      _save();
    }
  }

  void setDisplayName(String name) {
    final trimmed = name.trim();
    if (_profile != null && trimmed.isNotEmpty) {
      _profile!.customName = trimmed;
      _save();
    }
  }

  List<String> get unlockedRecipes => _profile?.unlockedRecipeIds ?? [];
  List<String> get unreadRecipeIds => _profile?.unreadRecipeIds ?? [];
  int get unreadRecipeCount => _profile?.unreadRecipeIds.length ?? 0;

  final Set<String> _pendingRecipeCollections = {};

  int get displayUnreadRecipeCount {
    final pendingInUnread = _pendingRecipeCollections
        .where(unreadRecipeIds.contains)
        .length;
    return (unreadRecipeCount - pendingInUnread).clamp(0, unreadRecipeCount);
  }

  void stageRecipeCollection(String recipeId) {
    _pendingRecipeCollections.add(recipeId);
    notifyListeners();
  }

  void completeRecipeCollection(String recipeId) {
    if (_pendingRecipeCollections.remove(recipeId)) {
      notifyListeners();
    }
  }

  bool isRecipeUnlocked(String id) =>
      _profile?.unlockedRecipeIds.contains(id) ?? false;
  bool isRecipeUnread(String id) =>
      _profile?.unreadRecipeIds.contains(id) ?? false;

  bool hasRecentlyPlayedGame() {
    if (_profile == null || _profile!.lastPlayedGameTime == 0) {
      return false;
    }

    final lastPlayedDate = DateTime.fromMillisecondsSinceEpoch(
      _profile!.lastPlayedGameTime,
    );
    final now = DateTime.now();

    final differenceInHours = now.difference(lastPlayedDate).inHours;

    return differenceInHours < 24;
  }

  void markGamePlayed() {
    if (_profile != null) {
      _profile!.lastPlayedGameTime = DateTime.now().millisecondsSinceEpoch;
      _save();
    }
  }

  void markTutorialComplete() {
    _profile?.isFirstTime = false;
    _save();
  }

  void markAutoEquippedInsight() {
    if (_profile != null) {
      _profile!.hasInsightAutoEquipped = true;
      _save();
    }
  }

  void unlockRecipe(String recipeId) {
    if (_profile != null) {
      if (!_profile!.unlockedRecipeIds.contains(recipeId)) {
        _profile?.unlockedRecipeIds = [
          ..._profile!.unlockedRecipeIds,
          recipeId,
        ];
        _profile?.unreadRecipeIds = [..._profile!.unreadRecipeIds, recipeId];
        _profileVersion++;
        _save();
      }
    }
  }

  void markRecipeAsRead(String recipeId) {
    if (_profile != null) {
      if (_profile!.unreadRecipeIds.contains(recipeId)) {
        _profile?.unreadRecipeIds.remove(recipeId);
        _profileVersion++;
        _save();
      }
    }
  }

  void checkCauldronRegen() {
    if (_profile == null || _profile!.cauldrons >= _maxCauldrons) return;
    if (_profile!.lastCauldronRegenTime == 0) return;

    final now = DateTime.now();
    final lastRegen = DateTime.fromMillisecondsSinceEpoch(
      _profile!.lastCauldronRegenTime,
    );
    final elapsed = now.difference(lastRegen);

    if (elapsed >= _regenDuration) {
      int earned = elapsed.inSeconds ~/ _regenDuration.inSeconds;

      _profile!.cauldrons += earned;

      if (_profile!.cauldrons >= _maxCauldrons) {
        _profile!.cauldrons = _maxCauldrons;
        _profile!.lastCauldronRegenTime = 0;
      } else {
        _profile!.lastCauldronRegenTime = lastRegen
            .add(_regenDuration * earned)
            .millisecondsSinceEpoch;
      }
      _save();
    }
  }

  bool spendCauldron() {
    checkCauldronRegen();
    if (_profile == null || _profile!.cauldrons <= 0) return false;

    if (_profile!.cauldrons == _maxCauldrons) {
      _profile!.lastCauldronRegenTime = DateTime.now().millisecondsSinceEpoch;
    }

    _profile!.cauldrons--;
    _save();
    return true;
  }

  void refillCauldrons() {
    if (_profile != null) {
      _profile!.cauldrons = _maxCauldrons;
      _profile!.lastCauldronRegenTime = 0;
      _save();
    }
  }

  void addDice(int amount) {
    int current = _profile?.dices ?? 0;
    _profile?.dices = current + amount;
    _save();
  }

  bool spendDice(int amount) {
    if (_profile == null) return false;
    int current = _profile!.dices;
    if (current < amount) return false;
    _profile!.dices = current - amount;
    _log.fine('Spent $amount dice: $current -> ${_profile!.dices}');
    _save();
    return true;
  }

  bool get hasClaimedDaily => _profile?.hasClaimedDaily ?? false;
  int get lastDailyClaimTime => _profile?.lastDailyClaimTime ?? 0;

  bool get shouldCatchUpReminder {
    if (_profile == null) return false;
    if (!_profile!.hasClaimedDaily) return false;
    if (!canClaimDaily()) return false;
    final lastCatchUp = DateTime.fromMillisecondsSinceEpoch(
      _profile!.lastDailyCatchUpTime,
    );
    return DateTime.now().difference(lastCatchUp) >= dailyClaimDuration;
  }

  Future<void> markCatchUpReminder() async {
    if (_profile == null) return;
    _profile!.lastDailyCatchUpTime = DateTime.now().millisecondsSinceEpoch;
    await _save();
  }

  bool canClaimDaily() {
    if (_profile == null) return true;
    if (!_profile!.hasClaimedDaily) return true;
    final lastClaim = DateTime.fromMillisecondsSinceEpoch(
      _profile!.lastDailyClaimTime,
    );
    final now = DateTime.now();
    return now.difference(lastClaim) >= dailyClaimDuration;
  }

  Duration timeUntilNextDailyClaim() {
    if (_profile == null || !_profile!.hasClaimedDaily) return Duration.zero;
    final lastClaim = DateTime.fromMillisecondsSinceEpoch(
      _profile!.lastDailyClaimTime,
    );
    final nextClaim = lastClaim.add(dailyClaimDuration);
    final now = DateTime.now();
    return nextClaim.isBefore(now) ? Duration.zero : nextClaim.difference(now);
  }

  Duration timeUntilNextCauldron() {
    if (_profile == null ||
        _profile!.cauldrons >= _maxCauldrons ||
        _profile!.lastCauldronRegenTime == 0) {
      return Duration.zero;
    }

    final now = DateTime.now();
    final lastRegen = DateTime.fromMillisecondsSinceEpoch(
      _profile!.lastCauldronRegenTime,
    );
    final nextCauldronTime = lastRegen.add(_regenDuration);

    if (now.isAfter(nextCauldronTime)) return Duration.zero;
    return nextCauldronTime.difference(now);
  }

  void claimDailyReward() {
    if (_profile != null) {
      _profile!.hasClaimedDaily = true;
      _profile!.lastDailyClaimTime = DateTime.now().millisecondsSinceEpoch;
      _profile!.lastDailyCatchUpTime = 0;
      addDice(15);
      _onDailyClaim?.call(
        DateTime.fromMillisecondsSinceEpoch(
          _profile!.lastDailyClaimTime,
        ).add(dailyClaimDuration),
      );
    }
  }

  void resetDailyClaim() {
    if (_profile != null) {
      _profile!.hasClaimedDaily = false;
      _save();
    }
  }

  int getPowerupCount(String itemId) {
    if (_profile == null) return 0;
    return _profile!.inventory[itemId] ?? 0;
  }

  void updatePowerupCount(String itemId, int change) {
    if (_profile != null) {
      int current = getPowerupCount(itemId);
      final newCount = (current + change).clamp(0, 999);
      _profile!.inventory[itemId] = newCount;
      _log.fine('Updated $itemId inventory: $current -> $newCount');
      _save();
    }
  }

  Future<void> _save() async {
    if (_profile != null) {
      notifyListeners();
      await _persistence.saveProfile(_profile!);
    }
  }

  Future<void> reset() async {
    if (_profile == null) {
      await load();
    }
    if (_profile == null) return;

    _profile!.isFirstTime = true;
    _profile!.cauldrons = _maxCauldrons;
    _profile!.lastCauldronRegenTime = 0;
    _profile!.lastPlayedGameTime = 0;
    _profile!.hasInsightAutoEquipped = false;
    _profile!.unlockedRecipeIds = [];
    _profile!.unreadRecipeIds = [];
    _profileVersion++;
    await _save();
  }
}
