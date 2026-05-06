class LazyLoader<T> {
  LazyLoader(this.builder);
  T? _value;
  final T Function() builder;

  T get value {
    _value ??= builder();
    return _value!;
  }
}
