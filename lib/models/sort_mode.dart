/// How the catalog is ordered.
enum SortMode {
  popular('Most popular'),
  rating('Top rated'),
  priceLow('Price: low to high'),
  priceHigh('Price: high to low'),
  duration('Shortest first');

  const SortMode(this.label);
  final String label;
}
