import 'dart:async';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:just_audio/just_audio.dart';
import 'package:youmusics/models/equalizer_state.dart';
import 'package:youmusics/providers/providers.dart';
import 'package:youmusics/services/audio_handler.dart';

final equalizerProvider =
    StateNotifierProvider<EqualizerController, EqualizerState>((ref) {
      final audioHandler = ref.watch(audioHandlerProvider);
      return EqualizerController(audioHandler.player);
    });

class EqualizerController extends StateNotifier<EqualizerState> {
  static const _channel = MethodChannel(
    'com.youmusics.equalizer/audio_effects',
  );

  final AudioPlayer _audioPlayer;
  StreamSubscription? _sessionIdSubscription;

  EqualizerController(this._audioPlayer) : super(EqualizerState.initial()) {
    _sessionIdSubscription = _audioPlayer.androidAudioSessionIdStream.listen((
      sessionId,
    ) {
      if (sessionId != null) {
        _init(sessionId);
        _sessionIdSubscription?.cancel();
      }
    });
  }

  @override
  void dispose() {
    _sessionIdSubscription?.cancel();
    super.dispose();
  }

  Future<void> _init(int sessionId) async {
    if (state.centerFrequencies.isNotEmpty) return;

    try {
      final result = await _channel.invokeMethod('init', {
        'sessionId': sessionId,
      });
      final bands = (result['bands'] as List).cast<int>();
      final centerFreqs = (result['centerFreqs'] as List).cast<int>();
      final bandLevelRange = (result['bandLevelRange'] as List).cast<int>();

      // Initialize state but DO NOT enable by default unless persisted state says so
      // Note: isEnabled defaults to false in initial(), so this is safe.
      state = state.copyWith(
        bandLevels: bands,
        centerFrequencies: centerFreqs,
        minDb: bandLevelRange[0].toDouble(),
        maxDb: bandLevelRange[1].toDouble(),
      );

      // If for some reason state WAS enabled before init (e.g. restoration), enforce it.
      if (state.isEnabled) {
        _channel.invokeMethod('setEnabled', {'enabled': true});
      }
    } on PlatformException catch (e) {
      // ignore: avoid_print
      print("Failed to init equalizer: '${e.message}'.");
    }
  }

  void toggleBypass(bool isEnabled) {
    state = state.copyWith(isEnabled: isEnabled);
    _channel.invokeMethod('setEnabled', {'enabled': isEnabled});
    _updateAudioProfile();
  }

  void updateBandLevel(int bandId, int level) {
    if (bandId >= state.bandLevels.length) return;
    final currentLevels = List<int>.from(state.bandLevels);
    // Safety clamp to prevent hardware errors
    currentLevels[bandId] = level.clamp(
      state.minDb.toInt(),
      state.maxDb.toInt(),
    );
    state = state.copyWith(bandLevels: currentLevels);

    _channel.invokeMethod('setBandLevel', {
      'bandId': bandId,
      'level': currentLevels[bandId],
    });
  }

  // --- SYNCHRONIZED LIFT LOGIC (ANTI-MASKING) ---

  void _updateAudioProfile() {
    if (state.centerFrequencies.length < 5) return; // Not ready

    if (!state.isEnabled) {
      for (var i = 0; i < 5; i++) {
        updateBandLevel(i, 0);
      }
      return;
    }

    final s = state;

    // 1. Bass Compensator: Lifts mids/highs relative to bass level
    final bassCompensator = s.deep.abs() * 0.6;

    // 2. Anchor Strategy Band Formulas
    final band0Gain = (s.deep + (s.punch * 0.2)) * s.maxDb;
    final band1Gain = (s.punch + (s.deep * 0.5) + (s.body * 0.2)) * s.maxDb;
    final band2Gain = (s.body + bassCompensator + (s.punch * 0.1)) * s.maxDb;
    final band3Gain = (s.clarity + bassCompensator + (s.body * 0.2)) * s.maxDb;
    final band4Gain =
        (s.sparkle + (s.deep * 0.4) + (s.clarity * 0.2)) * s.maxDb;

    // 3. Update all bands with the new blended values
    updateBandLevel(0, band0Gain.toInt());
    updateBandLevel(1, band1Gain.toInt());
    updateBandLevel(2, band2Gain.toInt());
    updateBandLevel(3, band3Gain.toInt());
    updateBandLevel(4, band4Gain.toInt());
  }

  // --- Setters for the 5 Knobs ---

  void setDeep(double value) {
    state = state.copyWith(deep: value);
    _updateAudioProfile();
  }

  void setPunch(double value) {
    state = state.copyWith(punch: value);
    _updateAudioProfile();
  }

  void setBody(double value) {
    state = state.copyWith(body: value);
    _updateAudioProfile();
  }

  void setClarity(double value) {
    state = state.copyWith(clarity: value);
    _updateAudioProfile();
  }

  void setSparkle(double value) {
    state = state.copyWith(sparkle: value);
    _updateAudioProfile();
  }
}
