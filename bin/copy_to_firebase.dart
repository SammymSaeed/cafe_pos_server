// One-time script: copies the old server's data (data/*.json) into Firestore.
// Run it from the cafe_pos_server folder:  dart run bin/copy_to_firebase.dart
// Safe to run again: it overwrites the same documents instead of adding copies.
import 'dart:convert';
import 'dart:io';

const project = 'cafe-pos-67ec7';
const apiKey = 'AIzaSyC_g3xFkPBRoOxCugHsNfh4fKYHjzPK6EQ'; // the web key from firebase_options.dart
const baseUrl =
    'https://firestore.googleapis.com/v1/projects/$project/databases/(default)/documents';

Future<void> main() async {
  final menu = jsonDecode(File('data/menu.json').readAsStringSync());
  final orders = jsonDecode(File('data/orders.json').readAsStringSync()) as List;

  await saveDoc('cafe/menu', {'items': menu});
  print('Menu copied: ${menu.length} items');

  await saveDoc('cafe/settings', {'taxRate': 0.16});
  print('Tax rate set to 16%');

  for (var i = 0; i < orders.length; i++) {
    await saveDoc('orders/old-order-${i + 1}', orders[i]);
  }
  print('Orders copied: ${orders.length}');
}

// Writes one document through Firestore's REST API (PATCH = create or replace).
Future<void> saveDoc(String path, Map<String, dynamic> data) async {
  final client = HttpClient();
  final request = await client.patchUrl(Uri.parse('$baseUrl/$path?key=$apiKey'));
  request.headers.contentType = ContentType.json;
  request.write(jsonEncode({'fields': toFields(data)}));
  final response = await request.close();
  final body = await response.transform(utf8.decoder).join();
  client.close();
  if (response.statusCode != 200) {
    throw Exception('Saving $path failed (${response.statusCode}): $body');
  }
}

// The REST API wants every value labelled with its type, like {"stringValue": "Latte"}.
Map<String, dynamic> toFields(Map<String, dynamic> map) {
  return map.map((key, value) => MapEntry(key, toValue(value)));
}

Map<String, dynamic> toValue(dynamic value) {
  if (value == null) return {'nullValue': null};
  if (value is bool) return {'booleanValue': value};
  if (value is int) return {'integerValue': '$value'};
  if (value is double) return {'doubleValue': value};
  if (value is String) return {'stringValue': value};
  if (value is List) {
    return {'arrayValue': {'values': value.map(toValue).toList()}};
  }
  return {'mapValue': {'fields': toFields(value as Map<String, dynamic>)}};
}
