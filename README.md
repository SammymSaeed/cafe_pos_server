# Café POS server

A small REST API written in **Dart** with [`shelf`](https://pub.dev/packages/shelf) and
[`shelf_router`](https://pub.dev/packages/shelf_router). It was the backend for
[Café POS](https://github.com/SammymSaeed/cafe_pos) before the app moved to Firebase.

Data is stored as JSON files in `data/`.

## Endpoints

| Method | Path | What it does |
|---|---|---|
| `GET` | `/menu` | The saved menu (404 if none saved yet) |
| `PUT` | `/menu` | Replace the whole menu (must be a JSON list) |
| `GET` | `/orders` | Every saved order, oldest first |
| `POST` | `/orders` | Add one order; returns its order number (201) |
| `GET` | `/settings` | The saved settings, such as the tax rate |
| `PUT` | `/settings` | Replace the settings (`taxRate` must be between 0 and 1) |

Bad input gets a `400` with a JSON error message, and every request is logged.

## Run it

```bash
dart pub get
dart run bin/server.dart
```

The server listens on port 8080. Try it:

```bash
curl http://localhost:8080/menu
```

## Moving to Firebase

`bin/copy_to_firebase.dart` is a one-time script that copied the data from `data/*.json`
into Cloud Firestore through the Firestore REST API.
