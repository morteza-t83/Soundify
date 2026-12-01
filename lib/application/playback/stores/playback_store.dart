import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../../core/models/track.dart';
import '../../../core/models/equalizer_preset.dart';
import '../../../data/playback/adapters/playback_engine.dart';

class PlaybackStore extends ChangeNotifier {
  PlaybackStore(this._engine) {
    _subscription = _engine.events.listen(_onEvent);
  }

  final PlaybackEngine _engine;
  late final StreamSubscription<PlaybackEvent> _subscription;
  EqualizerPreset _equalizerPreset = EqualizerPreset.normal;
  bool _equalizerSupported = false;
  bool _isApplyingEqualizer = false;
  int _equalizerGeneration = 0;

  EqualizerPreset get equalizerPreset => _equalizerPreset;
  bool get equalizerSupported => _equalizerSupported;
  bool get isApplyingEqualizer => _isApplyingEqualizer;

  Future<void> selectEqualizerPreset(EqualizerPreset preset) async {
    if (_disposed ||
        !_equalizerSupported ||
        _isApplyingEqualizer ||
        _isLoading) {
      return;
    }
    _equalizerPreset = preset;
    await _applyEqualizer();
  }

  Future<void> _applyEqualizer() async {
    final generation = ++_equalizerGeneration;
    final requestId = _requestId;
    final preset = _equalizerPreset;
    _isApplyingEqualizer = true;
    notifyListeners();
    final supported = await _engine.setEqualizerPreset(preset);
    if (!_isCurrent(requestId) || generation != _equalizerGeneration) return;
    _equalizerSupported = supported;
    _equalizerPreset = supported ? preset : EqualizerPreset.normal;
    _isApplyingEqualizer = false;
    notifyListeners();
  }

  List<Track> _queue = const [];
  int? _currentIndex;
  int _requestId = 0;
  bool _disposed = false;
  bool _wantsToPlay = false;
  bool _completed = false;
  bool _isPlaying = false;
  bool _isLoading = false;
  bool _isLoadingSource = false;
  bool _hasError = false;
  Duration _position = Duration.zero;
  Duration? _duration;

  List<Track> get queue => _queue;
  int? get currentIndex => _currentIndex;
  Track? get currentTrack =>
      _currentIndex == null ? null : _queue[_currentIndex!];
  bool get isPlaying => _isPlaying;
  bool get isLoading => _isLoading;
  bool get hasError => _hasError;
  Duration get position => _position;
  Duration get duration => _duration ?? currentTrack?.duration ?? Duration.zero;
  bool get hasNext =>
      _currentIndex != null && _currentIndex! + 1 < _queue.length;
  bool get hasPrevious => _currentIndex != null && _currentIndex! > 0;

  Future<void> playQueue(List<Track> tracks, {required int startIndex}) {
    RangeError.checkValidIndex(startIndex, tracks, 'startIndex');
    if (_disposed) return Future.value();
    _queue = List.unmodifiable(tracks);
    return _start(startIndex);
  }

  Future<void> _start(int index) async {
    final requestId = ++_requestId;
    ++_equalizerGeneration;
    _isApplyingEqualizer = false;
    _currentIndex = index;
    _hasError = false;
    _completed = false;
    _isLoading = true;
    _isLoadingSource = true;
    _isPlaying = false;
    _wantsToPlay = true;
    _position = Duration.zero;
    _duration = null;
    notifyListeners();
    try {
      await _engine.load(
        _queue[index],
        requestId: requestId,
        queue: _queue,
        startIndex: index,
      );
      if (!_isCurrent(requestId) || _hasError) return;
      await _applyEqualizer();
      if (!_isCurrent(requestId)) return;
      _isLoading = false;
      _isLoadingSource = false;
      if (_wantsToPlay) {
        await _engine.play();
        if (!_isCurrent(requestId) || _hasError) return;
        _isPlaying = _wantsToPlay;
      }
      notifyListeners();
    } catch (_) {
      _fail(requestId);
    }
  }

  bool _isCurrent(int requestId) => !_disposed && requestId == _requestId;

  void _onEvent(PlaybackEvent event) {
    if (!_isCurrent(event.requestId) ||
        currentTrack == null ||
        _hasError ||
        _completed) {
      return;
    }
    if (event.audioSessionChanged && !_isLoadingSource) {
      unawaited(_applyEqualizer());
    }
    final queueIndex = event.queueIndex;
    if (queueIndex != null && queueIndex >= 0 && queueIndex < _queue.length) {
      if (_currentIndex != queueIndex) _duration = null;
      _currentIndex = queueIndex;
    }
    if (event.phase == PlaybackPhase.failed) {
      _fail(event.requestId);
      return;
    }
    _position = event.position;
    _duration = event.duration ?? _duration;
    _isLoading = _isLoadingSource || event.phase == PlaybackPhase.loading;
    _isPlaying = event.playing;
    if (event.phase == PlaybackPhase.completed) {
      if (_completed) return;
      _completed = true;
      if (hasNext) {
        unawaited(_start(_currentIndex! + 1));
        return;
      }
      _isPlaying = false;
      _wantsToPlay = false;
      unawaited(_engine.stop().catchError((Object _) {}));
    }
    notifyListeners();
  }

  void _fail(int requestId) {
    if (!_isCurrent(requestId) || _hasError) return;
    _hasError = true;
    _isLoading = false;
    _isLoadingSource = false;
    _isPlaying = false;
    _wantsToPlay = false;
    unawaited(_engine.stop().catchError((Object _) {}));
    notifyListeners();
  }

  Future<void> play() async {
    if (_disposed || currentTrack == null || _hasError) return;
    if (_completed) return _start(_currentIndex!);
    _wantsToPlay = true;
    if (_isLoadingSource) return;
    await _control(_engine.play);
  }

  Future<void> pause() async {
    if (_disposed || currentTrack == null || _hasError) return;
    _wantsToPlay = false;
    await _control(_engine.pause);
  }

  Future<void> seek(Duration position) async {
    if (_disposed || currentTrack == null || _hasError || _isLoading) return;
    final target = Duration(
      microseconds: position.inMicroseconds.clamp(0, duration.inMicroseconds),
    );
    await _control(() => _engine.seek(target));
  }

  Future<void> _control(Future<void> Function() action) async {
    final requestId = _requestId;
    try {
      await action();
    } catch (_) {
      _fail(requestId);
    }
  }

  Future<void> next() async {
    if (!_disposed && hasNext) await _start(_currentIndex! + 1);
  }

  Future<void> previous() async {
    if (!_disposed && hasPrevious) await _start(_currentIndex! - 1);
  }

  Future<void> retry() async {
    if (!_disposed && _hasError && currentTrack != null) {
      await _start(_currentIndex!);
    }
  }

  void clear() {
    if (_disposed) return;
    ++_requestId;
    ++_equalizerGeneration;
    _equalizerPreset = EqualizerPreset.normal;
    _equalizerSupported = false;
    _isApplyingEqualizer = false;
    _queue = const [];
    _currentIndex = null;
    _isPlaying = _isLoading = _hasError = _wantsToPlay = _completed = false;
    _isLoadingSource = false;
    _position = Duration.zero;
    _duration = null;
    unawaited(_engine.stop().catchError((Object _) {}));
    notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    ++_requestId;
    unawaited(_subscription.cancel());
    unawaited(_engine.dispose());
    super.dispose();
  }
}
