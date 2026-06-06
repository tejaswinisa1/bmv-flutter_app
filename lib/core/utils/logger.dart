import 'package:logger/logger.dart';

/// Centralised app logger
final appLogger = Logger(
  printer: PrettyPrinter(
    methodCount: 1,
    errorMethodCount: 5,
    lineLength: 80,
    colors: true,
    printEmojis: true,
  ),
  // Change to Level.warning for release builds
  level: Level.debug,
);
