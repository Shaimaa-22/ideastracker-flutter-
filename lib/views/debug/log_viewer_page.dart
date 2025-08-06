import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'dart:convert';
import '../../utils/logger.dart';

class LogViewerPage extends StatefulWidget {
  const LogViewerPage({super.key});

  @override
  State<LogViewerPage> createState() => _LogViewerPageState();
}

class _LogViewerPageState extends State<LogViewerPage> {
  String _logContent = '';
  Map<String, dynamic> _logStats = {};
  bool _isLoading = true;
  String _selectedLevel = 'ALL';
  final List<String> _logLevels = [
    'ALL',
    'DEBUG',
    'INFO',
    'WARNING',
    'ERROR',
    'FATAL'
  ];

  @override
  void initState() {
    super.initState();
    _loadLogs();
    AppLogger.info('LogViewer', 'Log viewer page opened');
  }

  Future<void> _loadLogs() async {
    setState(() => _isLoading = true);

    try {
      final content = await AppLogger.instance.readLogFile();
      final stats = await AppLogger.instance.getLogStats();

      setState(() {
        _logContent = content;
        _logStats = stats;
        _isLoading = false;
      });

      AppLogger.debug('LogViewer', 'Logs loaded successfully', {
        'content_length': content.length,
        'stats': stats,
      });
    } catch (e, stackTrace) {
      await AppLogger.error('LogViewer', 'Failed to load logs', e, stackTrace);
      setState(() {
        _logContent = 'Error loading logs: $e';
        _isLoading = false;
      });
    }
  }

  List<Map<String, dynamic>> _parseLogEntries() {
    if (_logContent.isEmpty) return [];

    final entries = <Map<String, dynamic>>[];
    final lines = _logContent.split('\n');

    for (final line in lines) {
      if (line.trim().isEmpty) continue;

      try {
        final entry = jsonDecode(line) as Map<String, dynamic>;

        // Filter by selected level
        if (_selectedLevel != 'ALL' && entry['level'] != _selectedLevel) {
          continue;
        }

        entries.add(entry);
      } catch (e) {
        // Skip malformed lines
      }
    }

    entries.sort((a, b) {
      final aTime = DateTime.tryParse(a['timestamp'] ?? '') ?? DateTime.now();
      final bTime = DateTime.tryParse(b['timestamp'] ?? '') ?? DateTime.now();
      return bTime.compareTo(aTime);
    });

    return entries;
  }

  Color _getLevelColor(String level) {
    switch (level) {
      case 'DEBUG':
        return Colors.grey;
      case 'INFO':
        return Colors.blue;
      case 'WARNING':
        return Colors.orange;
      case 'ERROR':
        return Colors.red;
      case 'FATAL':
        return Colors.purple;
      default:
        return Colors.black;
    }
  }

  Widget _buildLogEntry(Map<String, dynamic> entry) {
    final timestamp = DateTime.tryParse(entry['timestamp'] ?? '');
    final level = entry['level'] ?? 'UNKNOWN';
    final tag = entry['tag'] ?? 'Unknown';
    final message = entry['message'] ?? '';
    final data = entry['data'];
    final stackTrace = entry['stack_trace'];

    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      child: ExpansionTile(
        leading: Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(
            color: _getLevelColor(level),
            shape: BoxShape.circle,
          ),
        ),
        title: Text(
          '[$level] $tag',
          style: TextStyle(
            fontWeight: FontWeight.bold,
            color: _getLevelColor(level),
          ),
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(message),
            if (timestamp != null)
              Text(
                _formatDateTime(timestamp),
                style: Theme.of(context).textTheme.bodySmall,
              ),
          ],
        ),
        children: [
          if (data != null)
            Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Data:',
                    style: Theme.of(context).textTheme.titleSmall,
                  ),
                  const SizedBox(height: 8),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.grey[100],
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      data.toString(),
                      style: const TextStyle(fontFamily: 'monospace'),
                    ),
                  ),
                ],
              ),
            ),
          if (stackTrace != null)
            Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Stack Trace:',
                    style: Theme.of(context).textTheme.titleSmall,
                  ),
                  const SizedBox(height: 8),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.red[50],
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      stackTrace.toString(),
                      style: const TextStyle(
                        fontFamily: 'monospace',
                        fontSize: 12,
                      ),
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  String _formatDateTime(DateTime dateTime) {
    final year = dateTime.year.toString();
    final month = dateTime.month.toString().padLeft(2, '0');
    final day = dateTime.day.toString().padLeft(2, '0');
    final hour = dateTime.hour.toString().padLeft(2, '0');
    final minute = dateTime.minute.toString().padLeft(2, '0');
    final second = dateTime.second.toString().padLeft(2, '0');

    return '$year-$month-$day $hour:$minute:$second';
  }

  Future<void> _copyLogsToClipboard() async {
    try {
      await Clipboard.setData(ClipboardData(text: _logContent));
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Logs copied to clipboard')),
        );
      }
      await AppLogger.info('LogViewer', 'Logs copied to clipboard');
    } catch (e, stackTrace) {
      await AppLogger.error('LogViewer', 'Failed to copy logs', e, stackTrace);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Failed to copy logs')),
        );
      }
    }
  }

  Future<void> _clearLogs() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Clear Logs'),
        content: const Text(
            'Are you sure you want to clear all logs? This action cannot be undone.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Clear'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      try {
        await AppLogger.instance.clearLogs();
        await _loadLogs();
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Logs cleared successfully')),
          );
        }
        await AppLogger.info('LogViewer', 'Logs cleared by user');
      } catch (e, stackTrace) {
        await AppLogger.error(
            'LogViewer', 'Failed to clear logs', e, stackTrace);
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Failed to clear logs')),
          );
        }
      }
    }
  }

  Future<void> _generateTestLogs() async {
    try {
      await AppLogger.debug(
          'Test', 'This is a debug message', {'test_data': 'debug_value'});
      await AppLogger.info(
          'Test', 'This is an info message', {'test_data': 'info_value'});
      await AppLogger.warning(
          'Test', 'This is a warning message', {'test_data': 'warning_value'});
      await AppLogger.error(
          'Test', 'This is an error message', Exception('Test exception'));
      await AppLogger.fatal('Test', 'This is a fatal message', Error());

      await _loadLogs();

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Test logs generated')),
        );
      }

      await AppLogger.info('LogViewer', 'Test logs generated');
    } catch (e, stackTrace) {
      await AppLogger.error(
          'LogViewer', 'Failed to generate test logs', e, stackTrace);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Log Viewer'),
        actions: [
          PopupMenuButton<String>(
            onSelected: (value) {
              switch (value) {
                case 'copy':
                  _copyLogsToClipboard();
                  break;
                case 'clear':
                  _clearLogs();
                  break;
                case 'test':
                  _generateTestLogs();
                  break;
                case 'refresh':
                  _loadLogs();
                  break;
              }
            },
            itemBuilder: (context) => [
              const PopupMenuItem(
                value: 'refresh',
                child: ListTile(
                  leading: Icon(Icons.refresh),
                  title: Text('Refresh'),
                ),
              ),
              const PopupMenuItem(
                value: 'copy',
                child: ListTile(
                  leading: Icon(Icons.copy),
                  title: Text('Copy All'),
                ),
              ),
              const PopupMenuItem(
                value: 'test',
                child: ListTile(
                  leading: Icon(Icons.bug_report),
                  title: Text('Generate Test Logs'),
                ),
              ),
              const PopupMenuItem(
                value: 'clear',
                child: ListTile(
                  leading: Icon(Icons.clear_all),
                  title: Text('Clear Logs'),
                ),
              ),
            ],
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : Column(
              children: [
                // Stats and filter section
                Container(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    children: [
                      // Stats
                      if (_logStats.isNotEmpty) ...[
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceAround,
                          children: [
                            _buildStatItem('Entries',
                                _logStats['total_entries']?.toString() ?? '0'),
                            _buildStatItem('Size',
                                '${_logStats['file_size_mb']?.toString() ?? '0'} MB'),
                            _buildStatItem(
                                'Errors',
                                _logStats['level_counts']?['ERROR']
                                        ?.toString() ??
                                    '0'),
                          ],
                        ),
                        const SizedBox(height: 16),
                      ],
                      // Filter
                      Row(
                        children: [
                          const Text('Filter: '),
                          const SizedBox(width: 8),
                          Expanded(
                            child: DropdownButton<String>(
                              value: _selectedLevel,
                              isExpanded: true,
                              onChanged: (value) {
                                setState(() {
                                  _selectedLevel = value ?? 'ALL';
                                });
                              },
                              items: _logLevels.map((level) {
                                return DropdownMenuItem(
                                  value: level,
                                  child: Text(level),
                                );
                              }).toList(),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const Divider(height: 1),
                // Log entries
                Expanded(
                  child: _logContent.isEmpty
                      ? const Center(
                          child: Text('No logs available'),
                        )
                      : ListView.builder(
                          itemCount: _parseLogEntries().length,
                          itemBuilder: (context, index) {
                            final entry = _parseLogEntries()[index];
                            return _buildLogEntry(entry);
                          },
                        ),
                ),
              ],
            ),
    );
  }

  Widget _buildStatItem(String label, String value) {
    return Column(
      children: [
        Text(
          value,
          style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                fontWeight: FontWeight.bold,
              ),
        ),
        Text(
          label,
          style: Theme.of(context).textTheme.bodySmall,
        ),
      ],
    );
  }
}
