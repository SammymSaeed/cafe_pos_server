import 'dart:convert';
import 'dart:io';

import 'package:shelf/shelf.dart';
import 'package:shelf/shelf_io.dart';
import 'package:shelf_router/shelf_router.dart';

final File menuFile = File('data/menu.json');
final File ordersFile = File('data/orders.json');
final File settingsFile = File('data/settings.json');

Future<Object?> readJsonFile(File file) async {
  if (!await file.exists()) {
    return null;
  }
  return jsonDecode(await file.readAsString());
}

Future<void> writeJsonFile(File file, Object? data) async {
  await file.parent.create(recursive: true);
  await file.writeAsString(jsonEncode(data));
}

Response jsonResponse(Object? data, {int status = 200}) {
  return Response(
    status,
    body: jsonEncode(data),
    headers: {'Content-Type': 'application/json'},
  );
}

Future<Object?> readBody(Request request) async {
  try {
    return jsonDecode(await request.readAsString());
  } on FormatException {
    return null;
  }
}

// GET /menu: the saved menu, or 404 if no menu has been saved yet.
Future<Response> getMenu(Request request) async {
  final menu = await readJsonFile(menuFile);
  if (menu == null) {
    return jsonResponse({'error': 'No menu saved yet'}, status: 404);
  }
  return jsonResponse(menu);
}

// PUT /menu: replace the whole menu.
Future<Response> putMenu(Request request) async {
  final menu = await readBody(request);
  if (menu is! List) {
    return jsonResponse({'error': 'The menu must be a JSON list'}, status: 400);
  }
  await writeJsonFile(menuFile, menu);
  return jsonResponse({'saved': menu.length});
}

// GET /orders: every saved order, oldest first.
Future<Response> getOrders(Request request) async {
  final orders = await readJsonFile(ordersFile) ?? [];
  return jsonResponse(orders);
}

// POST /orders: add one order.
Future<Response> postOrder(Request request) async {
  final order = await readBody(request);
  if (order is! Map) {
    return jsonResponse({'error': 'An order must be a JSON object'}, status: 400);
  }
  final orders = (await readJsonFile(ordersFile) ?? []) as List;
  orders.add(order);
  await writeJsonFile(ordersFile, orders);
  return jsonResponse({'orderNumber': orders.length}, status: 201);
}

// GET /settings: the saved settings, or 404 if none have been saved yet.
Future<Response> getSettings(Request request) async {
  final settings = await readJsonFile(settingsFile);
  if (settings == null) {
    return jsonResponse({'error': 'No settings saved yet'}, status: 404);
  }
  return jsonResponse(settings);
}

// PUT /settings: replace the settings. The tax rate must be between 0 and 1.
Future<Response> putSettings(Request request) async {
  final settings = await readBody(request);
  if (settings is! Map) {
    return jsonResponse({'error': 'Settings must be a JSON object'}, status: 400);
  }
  final taxRate = settings['taxRate'];
  if (taxRate is! num || taxRate < 0 || taxRate > 1) {
    return jsonResponse({'error': 'taxRate must be between 0 and 1'}, status: 400);
  }
  await writeJsonFile(settingsFile, settings);
  return jsonResponse(settings);
}

void main() async {
  final router = Router()
    ..get('/menu', getMenu)
    ..put('/menu', putMenu)
    ..get('/orders', getOrders)
    ..post('/orders', postOrder)
    ..get('/settings', getSettings)
    ..put('/settings', putSettings);

  final handler = const Pipeline()
      .addMiddleware(logRequests())
      .addHandler(router.call);

  final server = await serve(handler, InternetAddress.anyIPv4, 8080);
  print('Café POS server running at http://localhost:${server.port}');
}
