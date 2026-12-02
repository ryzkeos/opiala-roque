import 'package:flutter/material.dart';

import '../data/array_exception.dart';
import '../state/app_state.dart';
import 'empty_state.dart';
import 'fit_button.dart';

class AsyncView<T> extends StatefulWidget {
  const AsyncView({
    super.key,
    required this.load,
    required this.builder,
    this.reload_key,
  });

  final Future<T> Function(bool refresh) load;
  final Widget Function(BuildContext context, T data, Future<void> Function() refresh) builder;
  final Object? reload_key;

  @override
  State<AsyncView<T>> createState() => _AsyncViewState<T>();
}

class _AsyncViewState<T> extends State<AsyncView<T>> {
  T? _data;
  Object? _error;
  bool _has_data = false;
  bool _loading = true;
  int _ticket = 0;

  @override
  void initState() {
    super.initState();
    _fetch(false);
  }

  @override
  void didUpdateWidget(covariant AsyncView<T> old_widget) {
    super.didUpdateWidget(old_widget);
    if (old_widget.reload_key != widget.reload_key) {
      _has_data = false;
      _loading = true;
      _error = null;
      _fetch(false);
    }
  }

  Future<void> _fetch(bool refresh) async {
    final ticket = ++_ticket;
    final state = AppScope.read(context);
    try {
      final value = await widget.load(refresh);
      if (!mounted || ticket != _ticket) return;
      setState(() {
        _data = value;
        _has_data = true;
        _error = null;
        _loading = false;
      });
    } catch (error) {
      if (!mounted || ticket != _ticket) return;
      if (error is ArrayException && error.code == 'unauthorized') {
        state.session_expired();
        return;
      }
      setState(() {
        _error = error;
        _loading = false;
      });
    }
  }

  Future<void> _refresh() {
    if (_error != null) {
      setState(() {
        _error = null;
        _loading = true;
      });
    }
    return _fetch(true);
  }

  @override
  Widget build(BuildContext context) {
    if (_has_data && _error == null) {
      return widget.builder(context, _data as T, _refresh);
    }
    if (_loading) {
      return const Center(child: CircularProgressIndicator());
    }
    final message = _error is ArrayException
        ? (_error as ArrayException).message
        : 'Something went wrong. Try again.';
    return Center(
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            EmptyState(
              icon: Icons.cloud_off_rounded,
              title: 'Could Not Load',
              message: message,
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 48),
              child: FitButton(
                label: 'Retry',
                icon: Icons.refresh_rounded,
                on_pressed: _refresh,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
