import 'dart:html' as html;
import 'dart:typed_data';
import 'dart:async';
import 'dart:convert';

class CameraService {
  static Future<Uint8List?> takePicture() async {
    final completer = Completer<Uint8List?>();
    
    final input = html.FileUploadInputElement();
    input.accept = 'image/*';
    input.click();
    
    input.onChange.listen((e) async {
      if (input.files!.isNotEmpty) {
        final file = input.files!.first;
        final reader = html.FileReader();
        
        reader.onLoadEnd.listen((e) {
          if (reader.result != null) {
            final bytes = reader.result as List<int>;
            completer.complete(Uint8List.fromList(bytes));
          } else {
            completer.complete(null);
          }
        });
        
        reader.readAsArrayBuffer(file);
      } else {
        completer.complete(null);
      }
    });
    
    return completer.future;
  }

  static Future<String?> takePictureAsBase64() async {
    try {
      final imageBytes = await takePicture();
      if (imageBytes != null) {
        return base64Encode(imageBytes);
      }
      return null;
    } catch (e) {
      rethrow;
    }
  }
}