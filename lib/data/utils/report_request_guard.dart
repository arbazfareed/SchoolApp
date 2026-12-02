/// Tracks asynchronous report requests so stale responses cannot update UI state.
class ReportRequestGuard {
  int _generation = 0;

  int begin() => ++_generation;

  void invalidate() {
    _generation++;
  }

  bool isCurrent(int request) => request == _generation;
}
