import '../domain/library_ports.dart';
import 'hive_file_store.dart';

DocumentFileStore createFileStore(String userId) => HiveFileStore(userId);
