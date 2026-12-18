import 'package:equatable/equatable.dart';

import '../../models/booking_item.dart';

class CartState extends Equatable {
  /// Service fee added at checkout.
  static const double feeRate = 0.05;

  final List<BookingItem> items;
  const CartState(this.items);

  /// Seats in the basket: the number on the badges.
  int get travelers => items.fold(0, (sum, i) => sum + i.travelers);

  double get subtotal => items.fold(0, (sum, i) => sum + i.total);

  double get fee => (subtotal * feeRate).roundToDouble();

  double get total => subtotal + fee;

  bool get isEmpty => items.isEmpty;

  @override
  List<Object?> get props => [items];
}
