/// Memory only; owned by one signed-in workspace, never shared across accounts.
class HomeDataCache {
  HomeDataCache({DateTime Function()? now}) : _now = now ?? DateTime.now;
  final DateTime Function() _now;
  final _values = <String, Map<String, dynamic>>{};
  final _updated = <String, DateTime>{};
  final _pending = <String, Future<Map<String, dynamic>>>{};
  static const maxAge = Duration(seconds: 45);

  Map<String, dynamic>? peek(String key) => _values[key];

  Future<Map<String, dynamic>> read(
    String key,
    Future<Map<String, dynamic>> Function() fetch, {
    bool force = false,
  }) {
    if (_pending[key] case final pending?) return pending;
    if (!force &&
        _values.containsKey(key) &&
        _now().difference(_updated[key]!) < maxAge) {
      return Future.value(_values[key]);
    }
    final request = Future<Map<String, dynamic>>.sync(fetch)
        .then((value) {
          _values[key] = value;
          _updated[key] = _now();
          return value;
        })
        .whenComplete(() {
          _pending.remove(key);
        });
    _pending[key] = request;
    return request;
  }
}
