import 'package:flutter/material.dart';

import '../state/app_state.dart';

class DataLoader<T> extends StatefulWidget {
  const DataLoader({
    super.key,
    required this.load,
    required this.builder,
    this.reload_key,
  });

  final Future<T> Function() load;
  final Widget Function(BuildContext context, T data) builder;
  final Object? reload_key;

  @override
  State<DataLoader<T>> createState() => _DataLoaderState<T>();
}

class _DataLoaderState<T> extends State<DataLoader<T>> {
  T? _data;
  Object? _error;
  bool _has_data = false;
  int _ticket = 0;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    AppScope.of(context);
    _reload();
  }

  @override
  void didUpdateWidget(covariant DataLoader<T> old_widget) {
    super.didUpdateWidget(old_widget);
    if (old_widget.reload_key != widget.reload_key) {
      _reload();
    }
  }

  Future<void> _reload() async {
    final ticket = ++_ticket;
    try {
      final value = await widget.load();
      if (!mounted || ticket != _ticket) return;
      setState(() {
        _data = value;
        _has_data = true;
        _error = null;
      });
    } catch (error) {
      if (!mounted || ticket != _ticket) return;
      setState(() => _error = error);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_has_data) {
      return widget.builder(context, _data as T);
    }
    if (_error != null) {
      return Padding(
        padding: const EdgeInsets.all(24),
        child: Center(
          child: Text(
            'Something went wrong. $_error',
            maxLines: 3,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      );
    }
    return const Padding(
      padding: EdgeInsets.symmetric(vertical: 48),
      child: Center(child: CircularProgressIndicator()),
    );
  }
}
