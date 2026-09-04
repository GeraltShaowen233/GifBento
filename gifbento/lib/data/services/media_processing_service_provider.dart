import 'media_processing_service.dart';
import 'media_processing_service_stub.dart'
    if (dart.library.io) 'media_processing_service_native.dart'
    as implementation;

MediaProcessingService createMediaProcessingService() =>
    implementation.createMediaProcessingService();
