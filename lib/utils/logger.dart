import 'dart:io';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';

enum LogLevel {
  debug('DEBUG'),
  info('INFO'),
  warning('WARNING'),
  error('ERROR'),
  fatal('FATAL');

  const LogLevel(this.label);
  final String label;
}

class AppLogger {
  static AppLogger? _instance;
  static AppLogger get instance => _instance ??= AppLogger._();

  AppLogger._();

  File? _logFile;
  bool _isInitialized = false;
  final int _maxLogFileSize = 5 * 1024 * 1024;
  final int _maxLogFiles = 3;

  static const String _logFileName = 'app_logs.txt';
  static const String _logFilePrefix = 'app_logs_';
  static const String _lastClearFileName = 'last_clear.txt';

  Future<void> initialize() async {
    if (_isInitialized) return;

    try {
      final directory = await getApplicationDocumentsDirectory();
      final logDir = Directory('${directory.path}/logs');

      if (!await logDir.exists()) {
        await logDir.create(recursive: true);
      }

      _logFile = File('${logDir.path}/$_logFileName');

      if (!await _logFile!.exists()) {
        await _logFile!.create();
      }

      _isInitialized = true;

      await _writeToFile(
          LogLevel.info, 'Logger', 'Logger initialized successfully');

      await _cleanupOldLogs(logDir);

      await _checkAndClearDaily(logDir);
    } catch (e) {
      if (kDebugMode) {
        debugPrint('Failed to initialize logger: $e');
      }
    }
  }

  static Future<void> debug(String tag, String message, [dynamic data]) async {
    if (kDebugMode) {
      await instance._log(LogLevel.debug, tag, message, data);
    }
  }

  static Future<void> info(String tag, String message, [dynamic data]) async {
    await instance._log(LogLevel.info, tag, message, data);
  }

  static Future<void> warning(String tag, String message,
      [dynamic data]) async {
    await instance._log(LogLevel.warning, tag, message, data);
  }

  static Future<void> error(String tag, String message,
      [dynamic error, StackTrace? stackTrace]) async {
    await instance._log(LogLevel.error, tag, message, error, stackTrace);
  }

  static Future<void> fatal(String tag, String message,
      [dynamic error, StackTrace? stackTrace]) async {
    await instance._log(LogLevel.fatal, tag, message, error, stackTrace);
  }

  static Future<void> exception(String tag, String message, dynamic exception,
      [StackTrace? stackTrace]) async {
    final errorData = {
      'exception_type': exception.runtimeType.toString(),
      'exception_message': exception.toString(),
      if (stackTrace != null) 'stack_trace': stackTrace.toString(),
    };

    await instance._log(LogLevel.error, tag, message, errorData);
  }

  Future<void> _log(LogLevel level, String tag, String message,
      [dynamic data, StackTrace? stackTrace]) async {
    final timestamp = DateTime.now();
    final formattedMessage =
        _formatLogMessage(timestamp, level, tag, message, data, stackTrace);

    if (kDebugMode) {
      debugPrint(formattedMessage);
    }

    if (_isInitialized && _logFile != null) {
      await _writeToFile(level, tag, message, data, stackTrace);
    }
  }

  String _formatLogMessage(
      DateTime timestamp, LogLevel level, String tag, String message,
      [dynamic data, StackTrace? stackTrace]) {
    final timeStr = _formatDateTime(timestamp);
    final baseMessage = '[$timeStr] [${level.label}] [$tag] $message';

    if (data != null) {
      final dataStr = data is String ? data : _formatData(data);
      return '$baseMessage\nData: $dataStr';
    }

    if (stackTrace != null) {
      return '$baseMessage\nStackTrace: $stackTrace';
    }

    return baseMessage;
  }

  String _formatDateTime(DateTime dateTime) {
    final year = dateTime.year.toString();
    final month = dateTime.month.toString().padLeft(2, '0');
    final day = dateTime.day.toString().padLeft(2, '0');
    final hour = dateTime.hour.toString().padLeft(2, '0');
    final minute = dateTime.minute.toString().padLeft(2, '0');
    final second = dateTime.second.toString().padLeft(2, '0');
    final millisecond = dateTime.millisecond.toString().padLeft(3, '0');

    return '$year-$month-$day $hour:$minute:$second.$millisecond';
  }

  String _formatDateTimeForFile(DateTime dateTime) {
    final year = dateTime.year.toString();
    final month = dateTime.month.toString().padLeft(2, '0');
    final day = dateTime.day.toString().padLeft(2, '0');
    final hour = dateTime.hour.toString().padLeft(2, '0');
    final minute = dateTime.minute.toString().padLeft(2, '0');
    final second = dateTime.second.toString().padLeft(2, '0');

    return '$year$month$day' '_$hour$minute$second';
  }

  Future<void> _writeToFile(LogLevel level, String tag, String message,
      [dynamic data, StackTrace? stackTrace]) async {
    if (_logFile == null) return;

    try {
      await _rotateLogFileIfNeeded();

      final timestamp = DateTime.now();
      final logEntry =
          _createLogEntry(timestamp, level, tag, message, data, stackTrace);

      await _logFile!.writeAsString(
        '${jsonEncode(logEntry)}\n',
        mode: FileMode.append,
        flush: true,
      );
    } catch (e) {
      if (kDebugMode) {
        debugPrint('Failed to write to log file: $e');
      }
    }
  }

  Map<String, dynamic> _createLogEntry(
      DateTime timestamp, LogLevel level, String tag, String message,
      [dynamic data, StackTrace? stackTrace]) {
    final entry = {
      'timestamp': timestamp.toIso8601String(),
      'level': level.label,
      'tag': tag,
      'message': message,
      'thread': 'main',
    };

    if (data != null) {
      entry['data'] = _formatData(data);
    }

    if (stackTrace != null) {
      entry['stack_trace'] = stackTrace.toString();
    }

    return entry;
  }

  String _formatData(dynamic data) {
    try {
      if (data == null) return 'null';
      if (data is String) return data;
      if (data is Map || data is List) {
        return const JsonEncoder.withIndent('  ').convert(data);
      }
      return data.toString();
    } catch (e) {
      return 'Error formatting data: $e';
    }
  }

  Future<void> _rotateLogFileIfNeeded() async {
    if (_logFile == null) return;

    try {
      final fileSize = await _logFile!.length();

      if (fileSize > _maxLogFileSize) {
        final directory = _logFile!.parent;
        final timestamp = _formatDateTimeForFile(DateTime.now());
        final rotatedFileName = '$_logFilePrefix$timestamp.txt';
        final rotatedFile = File('${directory.path}/$rotatedFileName');

        await _logFile!.rename(rotatedFile.path);

        _logFile = File('${directory.path}/$_logFileName');
        await _logFile!.create();

        await _writeToFile(LogLevel.info, 'Logger', 'Log file rotated', {
          'old_file': rotatedFileName,
          'new_file': _logFileName,
          'file_size': fileSize,
        });
      }
    } catch (e) {
      if (kDebugMode) {
        debugPrint('Failed to rotate log file: $e');
      }
    }
  }

  Future<void> _cleanupOldLogs(Directory logDir) async {
    try {
      final files = await logDir.list().toList();
      final logFiles = files
          .whereType<File>()
          .where((file) => file.path.contains(_logFilePrefix))
          .toList();

      logFiles
          .sort((a, b) => b.lastModifiedSync().compareTo(a.lastModifiedSync()));

      if (logFiles.length > _maxLogFiles) {
        final filesToDelete = logFiles.skip(_maxLogFiles);
        for (final file in filesToDelete) {
          await file.delete();
          if (kDebugMode) {
            debugPrint('Deleted old log file: ${file.path}');
          }
        }
      }
    } catch (e) {
      if (kDebugMode) {
        debugPrint('Failed to cleanup old logs: $e');
      }
    }
  }

  Future<void> _checkAndClearDaily(Directory logDir) async {
    try {
      final file = File('${logDir.path}/$_lastClearFileName');

      final now = DateTime.now();
      final todayStr = '${now.year}-${now.month}-${now.day}';

      if (await file.exists()) {
        final lastClearDate = await file.readAsString();

        if (lastClearDate == todayStr) {
          return;
        }
      }

      await clearLogs();
      await file.writeAsString(todayStr);

      if (kDebugMode) {
        debugPrint('Logs cleared for new day: $todayStr');
      }
    } catch (e) {
      if (kDebugMode) {
        debugPrint('Failed in daily log check: $e');
      }
    }
  }

  String? get logFilePath => _logFile?.path;

  Future<List<File>> getLogFiles() async {
    try {
      if (_logFile == null) return [];

      final directory = _logFile!.parent;
      final files = await directory.list().toList();

      return files
          .whereType<File>()
          .where((file) =>
              file.path.endsWith('.txt') &&
              (file.path.contains(_logFileName) ||
                  file.path.contains(_logFilePrefix)))
          .toList();
    } catch (e) {
      if (kDebugMode) {
        debugPrint('Failed to get log files: $e');
      }
      return [];
    }
  }

  Future<String> readLogFile([File? specificFile]) async {
    try {
      final file = specificFile ?? _logFile;
      if (file == null || !await file.exists()) {
        return 'Log file not found';
      }

      return await file.readAsString();
    } catch (e) {
      return 'Error reading log file: $e';
    }
  }

  Future<void> clearLogs() async {
    try {
      if (_logFile != null && await _logFile!.exists()) {
        await _logFile!.writeAsString('');
        await info('Logger', 'Log file cleared');
      }
    } catch (e) {
      if (kDebugMode) {
        debugPrint('Failed to clear logs: $e');
      }
    }
  }

  Future<Map<String, dynamic>> getLogStats() async {
    try {
      if (_logFile == null || !await _logFile!.exists()) {
        return {'error': 'Log file not found'};
      }

      final content = await _logFile!.readAsString();
      final lines =
          content.split('\n').where((line) => line.isNotEmpty).toList();
      final fileSize = await _logFile!.length();
      final lastModified = await _logFile!.lastModified();

      final levelCounts = <String, int>{};
      for (final line in lines) {
        try {
          final logEntry = jsonDecode(line) as Map<String, dynamic>;
          final level = logEntry['level'] as String;
          levelCounts[level] = (levelCounts[level] ?? 0) + 1;
        } catch (_) {}
      }

      return {
        'file_path': _logFile!.path,
        'file_size_bytes': fileSize,
        'file_size_mb': (fileSize / (1024 * 1024)).toStringAsFixed(2),
        'total_entries': lines.length,
        'last_modified': lastModified.toIso8601String(),
        'level_counts': levelCounts,
      };
    } catch (e) {
      return {'error': 'Failed to get log stats: $e'};
    }
  }
}

extension ExceptionLogging on Exception {
  Future<void> log(String tag, String message, [StackTrace? stackTrace]) async {
    await AppLogger.exception(tag, message, this, stackTrace);
  }
}

extension ErrorLogging on Error {
  Future<void> log(String tag, String message) async {
    await AppLogger.exception(tag, message, this, stackTrace);
  }
}
