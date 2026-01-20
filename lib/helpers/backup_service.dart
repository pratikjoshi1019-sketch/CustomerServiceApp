
import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:file_picker/file_picker.dart';
import 'package:share_plus/share_plus.dart';
import 'package:path_provider/path_provider.dart';
import 'package:intl/intl.dart';
import 'web_downloader.dart' as web_downloader;

import '../models/customer.dart';
import '../helpers/database_helper.dart';

class BackupRestoreService {
  
  // --- EXPORT FUNCTIONALITY ---
  
  static Future<String?> exportData() async {
    try {
      // 1. Fetch all data
      final customers = await DatabaseHelper.instance.readAllCustomers();
      final List<Map<String, dynamic>> jsonList = customers.map((c) => c.toMap()).toList();
      final String jsonString = jsonEncode(jsonList);
      
      final String fileName = 'customer_data_backup_${DateFormat('yyyyMMdd_HHmmss').format(DateTime.now())}.json';

      if (kIsWeb) {
        // WEB: Trigger browser download via helper
        web_downloader.downloadJson(jsonString, fileName);
        return 'Backup downloaded as $fileName';
      } else {
        // MOBILE/DESKTOP: Save to temporary file and Share
        final directory = await getTemporaryDirectory();
        final file = File('${directory.path}/$fileName');
        await file.writeAsString(jsonString);
        
        // Share the file
        await Share.shareXFiles([XFile(file.path)], text: 'Customer Data Backup');
        return 'Backup ready to share';
      }
    } catch (e) {
      print('Export error: $e');
      return null;
    }
  }



  // --- IMPORT FUNCTIONALITY ---
  
  static Future<String> importData() async {
    try {
      FilePickerResult? result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['json'],
        withData: true, // Important for Web
      );

      if (result != null) {
        String content;
        if (kIsWeb) {
          // On Web, bytes are available
          final bytes = result.files.first.bytes;
          if (bytes == null) return 'Failed to read file';
          content = utf8.decode(bytes);
        } else {
          // On Mobile/Desktop, path is available
          final path = result.files.single.path;
          if (path == null) return 'Invalid file path';
          final file = File(path);
          content = await file.readAsString();
        }

        // Parse JSON
        List<dynamic> jsonList = jsonDecode(content);
        int count = 0;
        
        for (var item in jsonList) {
          // We need to handle ID conflicts. 
          // Option 1: Drop ID (new ID autogen). This creates duplicates if imported twice.
          // Option 2: Upsert (Update if ID exists).
          // Let's go with Upsert for "Restore" feel, OR Drop ID to safely Append.
          // "Restore" implies bringing back data. 
          // Best practice for "Move to new phone": Drop ID and Insert.
          // But check for duplicates based on properties? 
          // Let's just Insert (ignoring ID field from JSON or setting it null).
          
          Map<String, dynamic> map = item as Map<String, dynamic>;
          // Remove ID to allow auto-increment on new DB
          map.remove('id'); 
          
          final customer = Customer.fromMap(map);
          await DatabaseHelper.instance.create(customer);
          count++;
        }
        return 'Successfully restored $count records';
      } else {
        return 'Import cancelled';
      }
    } catch (e) {
      return 'Import Error: $e';
    }
  }
}
