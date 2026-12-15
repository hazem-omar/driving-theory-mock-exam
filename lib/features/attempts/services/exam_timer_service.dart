import 'dart:async';

class ExamTimerService {
  Timer? _timer;

  final StreamController<int> _controller = StreamController<int>.broadcast();

  Stream<int> get ticks => _controller.stream;

  void start(int durationInSeconds) {
    stop();

    var remainingSeconds = durationInSeconds;
    _controller.add(remainingSeconds);

    if (remainingSeconds <= 0) {
      _controller.add(0);
      return;
    }

    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      remainingSeconds--;
      _controller.add(remainingSeconds);

      if (remainingSeconds <= 0) {
        timer.cancel();
        _timer = null;
      }
    });
  }

  void stop() {
    _timer?.cancel();
    _timer = null;
  }

  Future<void> dispose() async {
    stop();
    await _controller.close();
  }
}
