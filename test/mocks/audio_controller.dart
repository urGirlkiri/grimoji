import 'package:grimoji/game/lifecycle.dart';
import 'package:grimoji/game/audio/audio_controller.dart';
import 'package:grimoji/game/audio/sounds/sfx.dart';
import 'package:grimoji/game/audio/voices/dialog.dart';
import 'package:grimoji/game/settings/controller.dart';

class MockAudioController implements AudioController {
  int playVoiceCallCount = 0;
  List<Dialog> playedVoices = [];
  bool disposeCalled = false;

  @override
  bool suppressSfx = false;

  @override
  void playVoice(Dialog type) {
    playVoiceCallCount++;
    playedVoices.add(type);
  }

  @override
  void playSfx(Sfx type, {double? playbackRate}) {}

  @override
  void playSfxLoop(Sfx type) {}

  @override
  void stopSfxLoop(Sfx type) {}

  @override
  void dispose() {
    disposeCalled = true;
  }

  @override
  void attachDependencies(
    AppLifecycleStateNotifier lifecycleNotifier,
    SettingsController settingsController,
  ) {}

  @override
  void playMenuMusic() {}

  @override
  void playLevelMusic() {}
}
