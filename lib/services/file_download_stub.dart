import 'dart:typed_data';
import 'package:file_picker/file_picker.dart';

Future<bool> downloadFile(String name, Uint8List bytes) async {
  final path = await FilePicker.platform.saveFile(fileName: name, bytes: bytes);
  return path != null;
}
