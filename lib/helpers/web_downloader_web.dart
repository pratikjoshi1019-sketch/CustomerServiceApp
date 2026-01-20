
// Web implementation
import 'dart:convert';
import 'package:universal_html/html.dart' as html;

void downloadJson(String content, String fileName) {
  // Create a blob
  final bytes = utf8.encode(content);
  final blob = html.Blob([bytes]);
  final url = html.Url.createObjectUrlFromBlob(blob);
  
  // Create anchor
  final anchor = html.AnchorElement(href: url)
    ..setAttribute('download', fileName)
    ..click();
    
  // Cleanup
  html.Url.revokeObjectUrl(url);
}
