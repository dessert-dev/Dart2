# Steppe Trails

A tour-booking app for Kazakhstan built with Flutter: canyons, mountain lakes, steppe safaris and
city walks. The catalog comes from a REST API, the weather at each meeting point from a second API,
the booking basket runs on BLoC, and a GPS travel diary keeps your photos from the trip.
Everything the user saves survives an app restart.

Mobile Development (RMPFlutter 3301), Narxoz University. Second project of the course.

## Screenshots

| Login | Explore (list) | Explore (grid) | Tour |
|---|---|---|---|
| ![Login](docs/screenshots/login.jpg) | ![List](docs/screenshots/list.jpg) | ![Grid](docs/screenshots/grid.jpg) | ![Tour](docs/screenshots/detail.jpg) |

| Booking basket | My trips | Travel diary | Profile, dark mode |
|---|---|---|---|
| ![Basket](docs/screenshots/basket.jpg) | ![Trips](docs/screenshots/trips.jpg) | ![Diary](docs/screenshots/diary.jpg) | ![Profile](docs/screenshots/profile_dark.jpg) |

## Features

- **Login** (Cubit): loading, error SnackBar, success navigation. Demo account: `traveler@narxoz.kz` / `steppe2026`.
- **Explore**: 33 tours from the network. Spinner, list or grid, error screen with **Retry Connection**,
  pull-to-refresh. Category chips send `?category=`; search (300 ms debounce) and 5 sort orders.
- **List / grid toggle**: list rows have a picture, title, region, rating and price (the old price
  crossed out on sale); the 2-column grid has HOT / NEW / -15% badges and the old price crossed out.
- **Tour page**: Hero picture, live **weather** at the meeting point (current + 2 days), description,
  highlights, what is included, departure dates, travelers stepper, live total.
- **Real seats**: every date shows its free seats ("8 seats", "Only 2 left" in red, "Sold out"
  crossed out). Seats you book are taken from that date, and a cancelled trip gives them back. The
  stepper and the basket never go above the free seats; the button says **In your basket** when
  every free seat is already there.
- **Booking basket** (CartBloc): the same tour on the same date is one line; travelers 1–10 and never
  more than the free seats; a line that no longer fits (seats taken, date passed) is marked red and
  checkout waits until it is fixed; tap a line to open its tour; swipe left deletes with **UNDO**;
  **Clear all** asks first, then UNDO; 5% service fee; checkout.
- **My trips**: every checkout gets a unique code like `ST-4821` and a status: "Starts in 5 days",
  "On the way" (from departure to the last day of the tour), "Completed". Swipe left cancels an
  upcoming trip (asks first, its seats are free again, UNDO puts it back if the seats are still
  free); a trip on the way cannot be cancelled; a completed one can be removed from the list.
- **Saved**: heart on any tour; the Saved tab works offline; swipe to remove with UNDO.
- **Live badges**: seats in the basket on the AppBar icon and on the Bookings tab, saved tours on the
  Saved tab, photos on the Diary tab.
- **Travel diary**: camera or gallery (80% quality, max 1600 px), GPS with high accuracy and a
  spinner, caption, full-screen photo with pinch zoom, delete with UNDO. Runtime permissions with a
  "Open Settings" dialog after "Don't ask again".
- **Profile**: your name (loaded on start), dark mode, packing list, secure vault with a masked
  partner API token, log out.
- **Packing list**: add (the same item twice is refused), tick, delete (swipe or trash button,
  UNDO), clear all, "Add essentials".
- **Tour pictures are drawn in code** (`CustomPainter`): every tour gets its own landscape, works
  offline, no image files to download.

## Lab works in this project

| Lab | Where |
|---|---|
| LW8 `ListView.separated`, `RefreshIndicator` (1.5 s), `Dismissible` + `Icons.delete`, SnackBar UNDO | `explore_screen.dart`, `bookings_screen.dart`, `tour_bloc.dart` (`refreshDelay`) |
| HW8 list tab (30+ items), 2-column grid with badges, toggle | `tour_list_tile.dart`, `tour_grid_card.dart`, `SegmentedButton` in `explore_screen.dart` |
| LW9 Provider, global basket with live badge | `app.dart`, `home_shell.dart`, `explore_screen.dart` |
| HW9 two providers in `MultiProvider`, tab counters, quantity +/- | `wishlist_provider.dart`, `trips_provider.dart`, `travelers_stepper.dart` |
| LW10 `http`, safe `fromJson`, `statusCode == 200`, try/catch, spinner → data → error + retry | `tour.dart`, `tour_service.dart`, `error_view.dart` |
| HW10 query parameters, detail screen, pull-to-refresh, second endpoint | `tour_service.dart` (`buildUri`), `weather_service.dart` (Open-Meteo), `tour_detail_screen.dart` |
| LW11 dark mode, user name, persistent notes as JSON, encrypted vault | `settings_provider.dart`, `packing_provider.dart`, `secure_vault.dart` |
| HW11 basket saved to SharedPreferences and restored on the first frame | `cart_bloc.dart` (`_load`, `_save`) |
| LW12 `AuthCubit` (Initial / Loading / Success / Error), `BlocConsumer`, `CartBloc` + `AddTourEvent` | `blocs/auth`, `login_screen.dart`, `blocs/cart` |
| HW12 catalog BLoC: `FetchToursEvent`, `FilterCategoryEvent`, Loading / Loaded / Error | `blocs/tours` |
| LW13 permissions, camera / gallery 80%, GPS `LocationAccuracy.high`, diary feed | `AndroidManifest.xml`, `Info.plist`, `permission_service.dart`, `photo_service.dart`, `location_service.dart`, `diary_screen.dart` |

## Run

```
flutter pub get
flutter run          # Android emulator, iOS simulator or a phone
flutter test
```

The catalog is `api/tours.json` in this repository, read from GitHub. Another server can be used:

```
flutter run --dart-define=TOURS_URL=https://example.com/tours.json
```

The weather comes from [Open-Meteo](https://open-meteo.com) (free, no API key).

## Dependencies

| Package | Why |
|---|---|
| `material_ui` | Material widgets (moved out of the Flutter SDK in 3.47) |
| `provider` | settings, wishlist, trips, packing list, diary |
| `flutter_bloc`, `equatable` | login, basket, catalog |
| `http` | catalog and weather APIs |
| `shared_preferences` | everything saved on the phone, as JSON |
| `flutter_secure_storage` | session token and partner API token, encrypted |
| `image_picker` | camera and gallery with compression |
| `geolocator` | GPS position |
| `permission_handler` | runtime camera permission, Settings shortcut |
| `path_provider` | diary photos are copied to the app folder |

## Project structure

```
lib/
  main.dart, app.dart   loads prefs and the session before the first frame; all providers and blocs
  blocs/        auth (AuthCubit), cart (CartBloc), tours (TourBloc)
  providers/    settings, wishlist, trips, packing, diary (+ JsonListStore helper)
  models/       tour, booking_item, trip, packing_item, diary_entry, weather, sort_mode
  services/     tour_service, weather_service, secure_vault, photo_service,
                location_service, permission_service, storage_keys
  screens/      login, home_shell (bottom nav), explore, tour_detail, saved, bookings,
                diary, new_entry, photo_viewer, profile, packing
  widgets/      tour_art (painted landscapes), cards, rating, badges, stepper, weather card, ...
  utils/        format (tenge, dates), snack, confirm
api/tours.json  the catalog served to the app
test/           unit, bloc and widget tests (fake HTTP client, in-memory vault)
```

## What is saved on the device

| Data | Where |
|---|---|
| Theme, name, basket, saved tours, trips, packing list, diary | `shared_preferences`, lists as JSON |
| Session token, partner API token | `flutter_secure_storage` (encrypted) |
| Diary photos | app documents folder (phone) / base64 in storage (browser) |
| Password | never saved |
| Catalog, weather | not saved: without internet the app shows the error screen with Retry |

The login is a demo without a server: the account is checked in the app and the token is generated
locally.

## Offline and restart check

1. Switch on dark mode, add a tour to the basket, tick an item in the packing list.
2. Close the app completely and open it again: theme, basket, badge, total and login are restored.
3. Switch on airplane mode and restart: the error screen appears.
4. Switch airplane mode off and press **Retry Connection**: the tours load.
