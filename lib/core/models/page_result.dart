class PageResult<T> {
  PageResult({required List<T> items, required this.nextPage})
    : items = List.unmodifiable(items);
  final List<T> items;
  final int? nextPage;
}
