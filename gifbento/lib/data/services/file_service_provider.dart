import 'file_service.dart';
import 'file_service_stub.dart' if (dart.library.io) 'file_service_native.dart' as implementation;

FileService createFileService() => implementation.createFileService();
