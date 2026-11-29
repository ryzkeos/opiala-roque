import 'dart:async';

import 'package:flutter/material.dart';

import '../../services/local_api.dart';
import 'states.dart';
import 'toast.dart';

class ReloadSignal extends ChangeNotifier {
  void reload() => notifyListeners();
}

class AsyncView extends StatefulWidget {
  const AsyncView({
    super.key,
    required this.load,
    required this.builder,
    this.signal,
    this.refresh_every,
  });
  final Future<AppData> Function() load;
  final Widget Function(
    BuildContext context,
    Map<String, Object?> data,
    Future<void> Function() reload,
  )
  builder;
  final ReloadSignal? signal;
  final Duration? refresh_every;

  @override
  State<AsyncView> createState() => _AsyncViewState();
}

class _AsyncViewState extends State<AsyncView> {
  AppData? _result;
  String? _error;
  Timer? _timer;
  int _generation = 0;

  @override
  void initState() {
    super.initState();
    widget.signal?.addListener(_reload);
    final interval = widget.refresh_every;
    if (interval != null) {
      _timer = Timer.periodic(interval, (_) => _reload());
    }
    _reload();
  }

  @override
  void dispose() {
    _timer?.cancel();
    widget.signal?.removeListener(_reload);
    super.dispose();
  }

  Future<void> _reload() async {
    final generation = ++_generation;
    await Future<void>.delayed(Duration.zero);
    if (!mounted) return;
    try {
      final result = await widget.load();
      if (!mounted || generation != _generation) return;
      setState(() {
        _result = result;
        _error = null;
      });
    } catch (error) {
      if (!mounted || generation != _generation) return;
      setState(() => _error = error_message(error));
    }
  }

  @override
  Widget build(BuildContext context) {
    final result = _result;
    if (result == null) {
      return _error == null
          ? const Skeleton()
          : ErrorState(message: _error!, on_retry: _reload);
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (_error != null) NoticeBanner(_error!),
        widget.builder(context, result.data, _reload),
      ],
    );
  }
}
