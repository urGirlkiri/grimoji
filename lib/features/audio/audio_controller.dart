// Copyright 2022, the Flutter project authors. Please see the AUTHORS file
// for details. All rights reserved. Use of this source code is governed by a
// BSD-style license that can be found in the LICENSE file.

import 'dart:async';
import 'dart:collection';
import 'dart:math';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/widgets.dart';
import 'package:grimoji/app/lifecycle.dart';
import 'package:grimoji/features/audio/models/song.dart';
import 'package:grimoji/features/audio/songs.dart';
import 'package:grimoji/features/audio/sounds/index.dart';
import 'package:grimoji/features/audio/sounds/sfx.dart';
import 'package:grimoji/features/audio/sounds/sfx_volume.dart';
import 'package:grimoji/features/audio/voices/dialog.dart';
import 'package:grimoji/features/audio/voices/index.dart';
import 'package:grimoji/features/settings/controller.dart';
import 'package:logging/logging.dart';

enum PlaylistType { none, menu, level }

class AudioController {
  static final _log = Logger('AudioController');

  final AudioPlayer _musicPlayer;
  final AudioPlayer _voicePlayer;

  /// This is a list of [AudioPlayer] instances which are rotated to play
  /// sound effects.
  final List<AudioPlayer> _sfxPlayers;

  /// A queue of pending SFX playback futures, one per player, used to avoid
  /// concurrent [setSource] calls on the same [AudioPlayer].
  late final List<Future<void>> _sfxPlayerFutures;

  /// A queue for the single voice player so overlapping voice calls don't race
  /// on [setSource].
  Future<void> _voicePlayerFuture = Future<void>.value();

  late final Future<void> _audioReady;

  int _currentSfxPlayer = 0;

  static const _sameSfxCooldown = Duration(milliseconds: 100);
  final Map<Sfx, DateTime> _lastSfxPlayedAt = {};

  final Queue<Song> _playlist;

  final Random _random = Random();

  SettingsController? _settings;

  ValueNotifier<AppLifecycleState>? _lifecycleNotifier;

  StreamSubscription<void>? _musicCompleteSubscription;

  final Set<String> _loadedSfx = {};

  final Set<int> _pendingSfxPlayers = {};

  final Map<Sfx, int> _loopingSfxPlayers = {};

  PlaylistType _currentPlaylist = PlaylistType.none;

  bool suppressSfx = false;

  int _activeTransitionId = 0;

  /// Creates an instance that plays music and sound.
  ///
  /// Use [polyphony] to configure the number of sound effects (SFX) that can
  /// play at the same time. A [polyphony] of `1` will always only play one
  /// sound (a new sound will stop the previous one). See discussion
  /// of [_sfxPlayers] to learn why this is the case.
  ///
  /// Background music does not count into the [polyphony] limit. Music will
  /// never be overridden by sound effects because that would be silly.
  AudioController({int polyphony = 4})
    : assert(polyphony >= 1),
      _musicPlayer = AudioPlayer(playerId: 'musicPlayer'),
      _voicePlayer = AudioPlayer(playerId: 'voicePlayer'),
      _sfxPlayers = Iterable.generate(
        polyphony,
        (i) => AudioPlayer(playerId: 'sfxPlayer#$i'),
      ).toList(growable: false),
      _playlist = Queue.of(List<Song>.of(menuSongs)..shuffle()) {
    _sfxPlayerFutures = List<Future<void>>.filled(
      polyphony,
      Future<void>.value(),
    );

    _musicCompleteSubscription = _musicPlayer.onPlayerComplete.listen(
      _handleSongFinished,
    );

    final audioContext = AudioContext(
      android: const AudioContextAndroid(
        isSpeakerphoneOn: false,
        stayAwake: false,
        contentType: AndroidContentType.sonification,
        usageType: AndroidUsageType.game,
        audioFocus: AndroidAudioFocus.none,
      ),
      iOS: AudioContextIOS(
        category: AVAudioSessionCategory.playback,
        options: const {AVAudioSessionOptions.mixWithOthers},
      ),
    );

    _audioReady = Future.wait<void>([
      _musicPlayer.setAudioContext(audioContext),
      _voicePlayer.setAudioContext(audioContext),
      for (final player in _sfxPlayers) player.setAudioContext(audioContext),
    ]).then<void>((_) {});

    unawaited(
      _preloadSfxs(const [
        Sfx.buttonTap,
        Sfx.ghostDive,
        Sfx.ghostHaunt,
        Sfx.bloodSplatter,
        Sfx.liteWhoosh,
        Sfx.mediumWhoosh,
        Sfx.strongWhoosh,
        Sfx.ufoFlight,
        Sfx.ufoBeam,
        Sfx.ufoAbduct,
        Sfx.wheelRoll,
        Sfx.glug,
      ]),
    );
  }

  /// Makes sure the audio controller is listening to changes
  /// of both the app lifecycle (e.g. suspended app) and to changes
  /// of settings (e.g. muted sound).
  void attachDependencies(
    AppLifecycleStateNotifier lifecycleNotifier,
    SettingsController settingsController,
  ) {
    _attachLifecycleNotifier(lifecycleNotifier);
    _attachSettings(settingsController);
  }

  void dispose() {
    _lifecycleNotifier?.removeListener(_handleAppLifecycle);
    _detachSettings();
    _musicCompleteSubscription?.cancel();
    _stopAllSound();
    _musicPlayer.dispose();
    _voicePlayer.dispose();
    for (final player in _sfxPlayers) {
      player.dispose();
    }
  }

  /// Plays a single sound effect, defined by [type].
  ///
  /// The controller will ignore this call when the attached settings'
  /// [SettingsController.audioOn] is `true` or if its
  /// [SettingsController.soundsOn] is `false`.
  void playSfx(Sfx type, {double? playbackRate}) {
    if (suppressSfx) return;
    final audioOn = _settings?.audioOn.value ?? false;
    if (!audioOn) {
      _log.fine(() => 'Ignoring playing sound ($type) because audio is muted.');
      return;
    }
    final soundsOn = _settings?.soundsOn.value ?? false;
    if (!soundsOn) {
      _log.fine(
        () => 'Ignoring playing sound ($type) because sounds are turned off.',
      );
      return;
    }

    final now = DateTime.now();
    final lastPlayedAt = _lastSfxPlayedAt[type];
    if (lastPlayedAt != null &&
        now.difference(lastPlayedAt) < _sameSfxCooldown) {
      return;
    }
    _lastSfxPlayedAt[type] = now;

    _log.fine(() => 'Playing sound: $type');
    final options = soundTypeToFilename(type);
    if (options.isEmpty) {
      _log.warning("No Sfx found for $type");
      return;
    }
    final filename = options[_random.nextInt(options.length)];
    _log.fine(() => '- Chosen filename: $filename');

    var currentIndex = -1;
    for (var i = 0; i < _sfxPlayers.length; i++) {
      if (_sfxPlayers[i].state != PlayerState.playing &&
          !_pendingSfxPlayers.contains(i)) {
        currentIndex = i;
        break;
      }
    }
    if (currentIndex == -1) {
      currentIndex = _currentSfxPlayer;
      _currentSfxPlayer = (_currentSfxPlayer + 1) % _sfxPlayers.length;
    }
    _pendingSfxPlayers.add(currentIndex);
    final currentPlayer = _sfxPlayers[currentIndex];

    final double finalVolume =
        soundTypeToVolume(type) * (_settings?.sfxVolume.value ?? 1.0);
    final assetPath = 'sfx/$filename';

    _sfxPlayerFutures[currentIndex] = _sfxPlayerFutures[currentIndex]
        .then(
          (_) => _playSfxAsset(
            currentPlayer,
            assetPath,
            finalVolume,
            playbackRate,
          ),
        )
        .whenComplete(() {
          _pendingSfxPlayers.remove(currentIndex);
        })
        .catchError((Object e, StackTrace s) {
          _log.warning('SFX playback failed for $assetPath', e, s);
        });
  }

  /// Plays [type] on a loop until [stopSfxLoop] is called.
  void playSfxLoop(Sfx type) {
    if (suppressSfx) return;
    final audioOn = _settings?.audioOn.value ?? false;
    if (!audioOn) return;
    final soundsOn = _settings?.soundsOn.value ?? false;
    if (!soundsOn) return;
    if (_loopingSfxPlayers.containsKey(type)) return;

    final options = soundTypeToFilename(type);
    if (options.isEmpty) return;
    final filename = options[_random.nextInt(options.length)];

    var currentIndex = -1;
    for (var i = 0; i < _sfxPlayers.length; i++) {
      if (_sfxPlayers[i].state != PlayerState.playing &&
          !_pendingSfxPlayers.contains(i)) {
        currentIndex = i;
        break;
      }
    }
    if (currentIndex == -1) {
      currentIndex = _currentSfxPlayer;
      _currentSfxPlayer = (_currentSfxPlayer + 1) % _sfxPlayers.length;
    }
    _pendingSfxPlayers.add(currentIndex);
    _loopingSfxPlayers[type] = currentIndex;
    final player = _sfxPlayers[currentIndex];
    final volume =
        soundTypeToVolume(type) * (_settings?.sfxVolume.value ?? 1.0);
    final assetPath = 'sfx/$filename';

    _sfxPlayerFutures[currentIndex] = _sfxPlayerFutures[currentIndex]
        .then((_) async {
          await _audioReady;
          await _ensureSfxLoaded(assetPath);
          await player.setReleaseMode(ReleaseMode.loop);
          await player.play(AssetSource(assetPath), volume: volume);
        })
        .whenComplete(() => _pendingSfxPlayers.remove(currentIndex))
        .catchError((Object e, StackTrace s) {
          _log.warning('SFX loop failed for $assetPath', e, s);
        });
  }

  void stopSfxLoop(Sfx type) {
    final index = _loopingSfxPlayers.remove(type);
    if (index == null) return;
    final player = _sfxPlayers[index];
    unawaited(() async {
      await player.setReleaseMode(ReleaseMode.release);
      await player.stop();
    }());
  }

  Future<void> _playSfxAsset(
    AudioPlayer player,
    String assetPath,
    double volume, [
    double? playbackRate,
  ]) async {
    try {
      await _audioReady;

      await _ensureSfxLoaded(assetPath);

      await player.stop();

      await player.setReleaseMode(ReleaseMode.release);
      await player.setSource(AssetSource(assetPath));
      await player.setVolume(volume);
      await player.setPlaybackRate(playbackRate ?? 1.0);
      await player.resume();
    } catch (e, stack) {
      _log.warning('Failed to play SFX $assetPath', e, stack);
    }
  }

  Future<void> _ensureSfxLoaded(String assetPath) async {
    if (_loadedSfx.contains(assetPath)) return;

    try {
      await AudioCache.instance.load(assetPath);
      _loadedSfx.add(assetPath);
    } catch (e, stack) {
      _log.warning('Failed to load SFX $assetPath: $e', e, stack);
    }
  }

  Future<void> _playVoiceAsset(String file, double volume) async {
    try {
      await _audioReady;
      await _voicePlayer.play(AssetSource('voice/$file'), volume: volume);
    } catch (e, stack) {
      _log.warning('Failed to play voice $file', e, stack);
    }
  }

  void playVoice(Dialog type) {
    if (_settings == null) {
      _log.warning('Settings not attached, cannot play voice');
      return;
    }

    final audioOn = _settings!.audioOn.value;
    if (!audioOn) {
      _log.fine(() => 'Ignoring playing voice ($type) because audio is muted.');
      return;
    }
    final soundsOn = _settings!.soundsOn.value;
    if (!soundsOn) {
      _log.fine(
        () => 'Ignoring playing voice ($type) because sounds are turned off.',
      );
      return;
    }

    final voices = Voices.voices[type] ?? [];
    if (voices.isEmpty) {
      _log.warning(() => 'No voices found for type: $type');
      return;
    }

    final voice = voices[_random.nextInt(voices.length)];
    final double currentVolume = _settings?.sfxVolume.value ?? 1.0;

    _voicePlayerFuture = _voicePlayerFuture
        .then((_) => _playVoiceAsset(voice.file, currentVolume))
        .catchError((Object e, StackTrace s) {
          _log.warning('Voice playback failed', e, s);
        });
  }

  /// Enables the [AudioController] to listen to [AppLifecycleState] events,
  /// and therefore do things like stopping playback when the game
  /// goes into the background.
  void _attachLifecycleNotifier(AppLifecycleStateNotifier lifecycleNotifier) {
    _lifecycleNotifier?.removeListener(_handleAppLifecycle);

    lifecycleNotifier.addListener(_handleAppLifecycle);
    _lifecycleNotifier = lifecycleNotifier;
  }

  /// Enables the [AudioController] to track changes to settings.
  /// Namely, when any of [SettingsController.audioOn],
  /// [SettingsController.musicOn] or [SettingsController.soundsOn] changes,
  /// the audio controller will act accordingly.
  void _attachSettings(SettingsController settingsController) {
    if (_settings == settingsController) {
      // Already attached to this instance. Nothing to do.
      return;
    }

    // Remove handlers from the old settings controller if present
    final oldSettings = _settings;
    if (oldSettings != null) {
      oldSettings.audioOn.removeListener(_audioOnHandler);
      oldSettings.musicOn.removeListener(_musicOnHandler);
      oldSettings.soundsOn.removeListener(_soundsOnHandler);
      oldSettings.sfxVolume.removeListener(_volumeHandler);
      oldSettings.musicVolume.removeListener(_volumeHandler);
    }

    _settings = settingsController;

    // Add handlers to the new settings controller
    settingsController.audioOn.addListener(_audioOnHandler);
    settingsController.musicOn.addListener(_musicOnHandler);
    settingsController.soundsOn.addListener(_soundsOnHandler);
    settingsController.sfxVolume.addListener(_volumeHandler);
    settingsController.musicVolume.addListener(_volumeHandler);
  }

  void _detachSettings() {
    final settings = _settings;
    if (settings == null) return;

    settings.audioOn.removeListener(_audioOnHandler);
    settings.musicOn.removeListener(_musicOnHandler);
    settings.soundsOn.removeListener(_soundsOnHandler);
    settings.sfxVolume.removeListener(_volumeHandler);
    settings.musicVolume.removeListener(_volumeHandler);
    _settings = null;
  }

  void _audioOnHandler() {
    _log.fine('audioOn changed to ${_settings!.audioOn.value}');
    if (_settings!.audioOn.value) {
      // All sound just got un-muted. Audio is on.
      if (_settings!.musicOn.value) {
        _startOrResumeMusic();
      }
    } else {
      // All sound just got muted. Audio is off.
      _stopAllSound();
    }
  }

  void _handleAppLifecycle() {
    switch (_lifecycleNotifier!.value) {
      case AppLifecycleState.paused:
      case AppLifecycleState.detached:
      case AppLifecycleState.hidden:
        _stopAllSound();
      case AppLifecycleState.resumed:
        if (_settings!.audioOn.value && _settings!.musicOn.value) {
          _startOrResumeMusic();
        }
      case AppLifecycleState.inactive:
        // No need to react to this state change.
        break;
    }
  }

  void _handleSongFinished(void _) {
    _log.info('Last song finished playing.');
    // Move the song that just finished playing to the end of the playlist.
    _playlist.addLast(_playlist.removeFirst());
    // Play the song at the beginning of the playlist.
    _playCurrentSongInPlaylist();
  }

  void _musicOnHandler() {
    if (_settings!.musicOn.value) {
      // Music got turned on.
      if (_settings!.audioOn.value) {
        _startOrResumeMusic();
      }
    } else {
      // Music got turned off.
      _musicPlayer.pause();
    }
  }

  Future<void> _playCurrentSongInPlaylist({double? initialVolume}) async {
    _log.info(() => 'Playing ${_playlist.first} now.');
    final double targetVolume =
        initialVolume ?? _settings?.musicVolume.value ?? 1.0;
    try {
      await _audioReady;
      await _musicPlayer.play(
        AssetSource('music/${_playlist.first.filename}'),
        volume: targetVolume,
      );
    } catch (e) {
      _log.severe('Could not play song ${_playlist.first}', e);
    }
  }

  Future<void> _preloadSfxs(Iterable<Sfx> types) async {
    _log.info('Preloading ${types.length} priority sound effects');
    for (final type in types) {
      for (final filename in soundTypeToFilename(type)) {
        await _ensureSfxLoaded('sfx/$filename');
      }
    }
  }

  void _soundsOnHandler() {
    for (final player in _sfxPlayers) {
      if (player.state == PlayerState.playing) {
        player.stop();
      }
    }
    if (_voicePlayer.state == PlayerState.playing) _voicePlayer.stop();
  }

  void _volumeHandler() {
    _musicPlayer.setVolume(_settings!.musicVolume.value);
  }

  void _startOrResumeMusic() async {
    if (_musicPlayer.source == null) {
      _log.info(
        'No music source set. '
        'Start playing the current song in playlist.',
      );
      await _playCurrentSongInPlaylist();
      return;
    }

    _log.info('Resuming paused music.');
    try {
      _musicPlayer.resume();
    } catch (e) {
      // Sometimes, resuming fails with an "Unexpected" error.
      _log.severe('Error resuming music', e);
      // Try starting the song from scratch.
      _playCurrentSongInPlaylist();
    }
  }

  void playMenuMusic() {
    if (_currentPlaylist == PlaylistType.menu) return;

    _log.info('Switching to menu music.');
    _currentPlaylist = PlaylistType.menu;
    _transitionToPlaylist(List.of(menuSongs)..shuffle());
  }

  void playLevelMusic() {
    if (_currentPlaylist == PlaylistType.level) return;

    _log.info('Switching to level music.');
    _currentPlaylist = PlaylistType.level;
    _transitionToPlaylist(List.of(levelSongs)..shuffle());
  }

  Future<void> _transitionToPlaylist(List<Song> songs) async {
    final int transitionId = ++_activeTransitionId;

    if (_musicPlayer.state == PlayerState.playing) {
      await _fadeOutMusic(transitionId);
      if (transitionId != _activeTransitionId) return;
    }

    _playlist.clear();
    _playlist.addAll(songs);

    if (_settings?.audioOn.value == true && _settings?.musicOn.value == true) {
      await _playCurrentSongInPlaylist(initialVolume: 0.0);
      if (transitionId != _activeTransitionId) return;
      await _fadeInMusic(transitionId);
    }
  }

  Future<void> _fadeOutMusic(int transitionId) async {
    const steps = 10;
    const stepDuration = Duration(milliseconds: 30);
    final currentVolume = _settings?.musicVolume.value ?? 1.0;

    for (int i = 0; i <= steps; i++) {
      if (transitionId != _activeTransitionId) return; // Abort if overridden
      final volume = currentVolume * (1 - i / steps);
      await _musicPlayer.setVolume(volume.clamp(0.0, 1.0));
      await Future.delayed(stepDuration);
    }

    _musicPlayer.stop();
  }

  Future<void> _fadeInMusic(int transitionId) async {
    const steps = 10;
    const stepDuration = Duration(milliseconds: 30);
    final targetVolume = _settings?.musicVolume.value ?? 1.0;

    for (int i = 0; i <= steps; i++) {
      if (transitionId != _activeTransitionId) return;
      final volume = targetVolume * i / steps;
      await _musicPlayer.setVolume(volume.clamp(0.0, 1.0));
      await Future.delayed(stepDuration);
    }
  }

  void _stopAllSound() {
    _log.info('Stopping all sound');
    _musicPlayer.pause();
    _voicePlayer.pause();
    _loopingSfxPlayers.clear();
    for (final player in _sfxPlayers) {
      player.stop();
    }
  }
}
