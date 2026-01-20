
import 'package:sqflite_common/sqlite_api.dart';

// Interface that both implementations must satisfy (or just return the factory)
Future<DatabaseFactory> getDatabaseFactory() async {
  throw UnsupportedError('Cannot create a database factory');
}
