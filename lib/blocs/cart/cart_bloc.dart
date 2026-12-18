import 'dart:convert';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../models/booking_item.dart';
import '../../services/storage_keys.dart';
import 'cart_event.dart';
import 'cart_state.dart';

/// LW12: the booking basket as a BLoC. LW11 homework: every change is saved
/// to SharedPreferences as JSON, and the constructor reads it back, so after
/// the app is killed the basket, the badges and the total are back on the
/// very first frame.
class CartBloc extends Bloc<CartEvent, CartState> {
  final SharedPreferences prefs;

  CartBloc({required this.prefs}) : super(CartState(_load(prefs))) {
    on<AddTourEvent>(_onAdd);
    on<ChangeTravelersEvent>(_onChange);
    on<RemoveBookingEvent>(_onRemove);
    on<RestoreBookingEvent>(_onRestore);
    on<ClearCartEvent>((event, emit) => _save(emit, const []));
    on<RestoreCartEvent>((event, emit) => _save(emit, event.items));
  }

  static List<BookingItem> _load(SharedPreferences prefs) {
    final raw = prefs.getString(StorageKeys.cart);
    if (raw == null) return const [];
    try {
      return (jsonDecode(raw) as List)
          .whereType<Map>()
          .map((m) => BookingItem.fromJson(m.cast<String, dynamic>()))
          .toList();
    } catch (_) {
      return const []; // damaged data: start with an empty basket
    }
  }

  void _onAdd(AddTourEvent event, Emitter<CartState> emit) {
    final added = BookingItem(
      tour: event.tour,
      date: event.date,
      travelers: event.travelers,
    ).copyWith();
    final index = state.items.indexWhere((i) => i.key == added.key);
    // Always a NEW list: Equatable compares the old and new state, and the
    // same list object would look "unchanged", so the UI would not rebuild.
    final items = [...state.items];
    if (index == -1) {
      items.add(added);
    } else {
      items[index] = items[index].copyWith(
        travelers: items[index].travelers + added.travelers,
      );
    }
    _save(emit, items);
  }

  void _onChange(ChangeTravelersEvent event, Emitter<CartState> emit) {
    _save(emit, [
      for (final i in state.items)
        i.key == event.key
            ? i.copyWith(travelers: i.travelers + event.delta)
            : i,
    ]);
  }

  void _onRemove(RemoveBookingEvent event, Emitter<CartState> emit) {
    _save(emit, state.items.where((i) => i.key != event.key).toList());
  }

  void _onRestore(RestoreBookingEvent event, Emitter<CartState> emit) {
    if (state.items.any((i) => i.key == event.item.key)) return;
    final items = [...state.items];
    items.insert(event.index.clamp(0, items.length), event.item);
    _save(emit, items);
  }

  void _save(Emitter<CartState> emit, List<BookingItem> items) {
    emit(CartState(List.unmodifiable(items)));
    prefs.setString(
      StorageKeys.cart,
      jsonEncode(items.map((i) => i.toJson()).toList()),
    );
  }
}
