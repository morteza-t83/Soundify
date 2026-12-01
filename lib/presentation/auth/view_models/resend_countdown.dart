import 'dart:async';

class ResendCountdown {
  ResendCountdown(this._now, this._onTick);
  final DateTime Function() _now;
  final void Function() _onTick;
  Timer? _timer;
  DateTime? _deadline;
  int seconds = 0;

  DateTime start(Duration delay) {
    cancel();
    _deadline = _now().add(delay);
    _update();
    if (seconds > 0) {
      _timer = Timer.periodic(const Duration(seconds: 1), (_) {
        _update();
        _onTick();
      });
    }
    return _deadline!;
  }

  void _update() {
    final remaining = _deadline!.difference(_now()).inMilliseconds;
    seconds = remaining <= 0 ? 0 : (remaining / 1000).ceil();
    if (seconds == 0) cancel();
  }

  void cancel() => _timer?.cancel();
}
