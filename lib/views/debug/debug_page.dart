import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../utils/logger.dart';
import 'log_viewer_page.dart';

class DebugPanel extends StatefulWidget {
  const DebugPanel({super.key});

  @override
  State<DebugPanel> createState() => _DebugPanelState();
}

class _DebugPanelState extends State<DebugPanel> {
  Map<String, dynamic> _logStats = {};
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadLogStats();
  }

  Future<void> _loadLogStats() async {
    setState(() => _isLoading = true);

    try {
      final stats = await AppLogger.instance.getLogStats();
      setState(() {
        _logStats = stats;
        _isLoading = false;
      });
    } catch (e) {
      await AppLogger.error('DebugPanel', 'Failed to load log stats', e);
      setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Debug Panel'),
        backgroundColor: theme.colorScheme.surface,
        elevation: 0,
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildQuickActions(context, theme),
                  const SizedBox(height: 24),
                  _buildLogStats(theme),
                  const SizedBox(height: 24),
                  _buildSystemInfo(theme),
                ],
              ),
            ),
    );
  }

  Widget _buildQuickActions(BuildContext context, ThemeData theme) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Quick Actions',
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 16),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                _buildActionButton(
                  context,
                  'View Logs',
                  Icons.list_alt,
                  () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => const LogViewerPage(),
                    ),
                  ),
                  theme.colorScheme.primary,
                ),
                _buildActionButton(
                  context,
                  'Generate Test Logs',
                  Icons.bug_report,
                  _generateTestLogs,
                  theme.colorScheme.secondary,
                ),
                _buildActionButton(
                  context,
                  'Clear Logs',
                  Icons.clear_all,
                  _clearLogs,
                  theme.colorScheme.error,
                ),
                _buildActionButton(
                  context,
                  'Copy Stats',
                  Icons.copy,
                  _copyStatsToClipboard,
                  theme.colorScheme.tertiary,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildActionButton(
    BuildContext context,
    String label,
    IconData icon,
    VoidCallback onPressed,
    Color color,
  ) {
    return ElevatedButton.icon(
      onPressed: onPressed,
      icon: Icon(icon, size: 18),
      label: Text(label),
      style: ElevatedButton.styleFrom(
        backgroundColor: color.withValues(alpha: 0.1),
        foregroundColor: color,
        elevation: 0,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      ),
    );
  }

  Widget _buildLogStats(ThemeData theme) {
    if (_logStats.isEmpty || _logStats.containsKey('error')) {
      return Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Log Statistics',
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 16),
              Text(
                _logStats['error'] ?? 'No log data available',
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.colorScheme.error,
                ),
              ),
            ],
          ),
        ),
      );
    }

    final levelCounts =
        _logStats['level_counts'] as Map<String, dynamic>? ?? {};

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Log Statistics',
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: _buildStatItem(
                    'Total Entries',
                    _logStats['total_entries']?.toString() ?? '0',
                    Icons.list,
                    theme.colorScheme.primary,
                  ),
                ),
                Expanded(
                  child: _buildStatItem(
                    'File Size',
                    '${_logStats['file_size_mb'] ?? '0'} MB',
                    Icons.storage,
                    theme.colorScheme.secondary,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Text(
              'Log Levels',
              style: theme.textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 8),
            ...levelCounts.entries.map((entry) {
              Color color;
              IconData icon;

              switch (entry.key) {
                case 'ERROR':
                  color = theme.colorScheme.error;
                  icon = Icons.error;
                  break;
                case 'WARNING':
                  color = Colors.orange;
                  icon = Icons.warning;
                  break;
                case 'INFO':
                  color = theme.colorScheme.primary;
                  icon = Icons.info;
                  break;
                case 'DEBUG':
                  color = Colors.grey;
                  icon = Icons.bug_report;
                  break;
                default:
                  color = theme.colorScheme.onSurface;
                  icon = Icons.circle;
              }

              return Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Row(
                  children: [
                    Icon(icon, size: 16, color: color),
                    const SizedBox(width: 8),
                    Text(
                      entry.key,
                      style:
                          TextStyle(color: color, fontWeight: FontWeight.w500),
                    ),
                    const Spacer(),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 8, vertical: 2),
                      decoration: BoxDecoration(
                        color: color.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        entry.value.toString(),
                        style: TextStyle(
                          color: color,
                          fontWeight: FontWeight.bold,
                          fontSize: 12,
                        ),
                      ),
                    ),
                  ],
                ),
              );
            })
          ],
        ),
      ),
    );
  }

  Widget _buildStatItem(
      String label, String value, IconData icon, Color color) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Column(
        children: [
          Icon(icon, color: color, size: 24),
          const SizedBox(height: 8),
          Text(
            value,
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: color,
            ),
          ),
          Text(
            label,
            style: TextStyle(
              fontSize: 12,
              color: color.withValues(alpha: 0.8),
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  Widget _buildSystemInfo(ThemeData theme) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'System Information',
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 16),
            _buildInfoRow('Log File Path', _logStats['file_path'] ?? 'Unknown'),
            _buildInfoRow('Last Modified', _formatLastModified()),
            _buildInfoRow('App Version', '1.0.0'),
            _buildInfoRow('Flutter Version', 'Latest'),
          ],
        ),
      ),
    );
  }

  Widget _buildInfoRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 120,
            child: Text(
              label,
              style: const TextStyle(fontWeight: FontWeight.w500),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(fontFamily: 'monospace'),
            ),
          ),
        ],
      ),
    );
  }

  String _formatLastModified() {
    final lastModified = _logStats['last_modified'] as String?;
    if (lastModified == null) return 'Unknown';

    try {
      final dateTime = DateTime.parse(lastModified);
      return '${dateTime.day}/${dateTime.month}/${dateTime.year} ${dateTime.hour}:${dateTime.minute.toString().padLeft(2, '0')}';
    } catch (e) {
      return lastModified;
    }
  }

  Future<void> _generateTestLogs() async {
    try {
      await AppLogger.debug(
          'DebugPanel', 'Test debug message', {'test': 'debug_data'});
      await AppLogger.info(
          'DebugPanel', 'Test info message', {'test': 'info_data'});
      await AppLogger.warning(
          'DebugPanel', 'Test warning message', {'test': 'warning_data'});
      await AppLogger.error(
          'DebugPanel', 'Test error message', Exception('Test exception'));
      await AppLogger.fatal('DebugPanel', 'Test fatal message', Error());

      await _loadLogStats();

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Test logs generated successfully'),
            backgroundColor: Colors.green,
          ),
        );
      }
    } catch (e) {
      await AppLogger.error('DebugPanel', 'Failed to generate test logs', e);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Failed to generate test logs'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  Future<void> _clearLogs() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Clear All Logs'),
        content: const Text(
          'Are you sure you want to clear all logs? This action cannot be undone.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: const Text('Clear'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      try {
        await AppLogger.instance.clearLogs();
        await _loadLogStats();

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Logs cleared successfully'),
              backgroundColor: Colors.green,
            ),
          );
        }
      } catch (e) {
        await AppLogger.error('DebugPanel', 'Failed to clear logs', e);
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Failed to clear logs'),
              backgroundColor: Colors.red,
            ),
          );
        }
      }
    }
  }

  Future<void> _copyStatsToClipboard() async {
    try {
      final statsText = '''
Debug Panel Statistics
=====================

Total Log Entries: ${_logStats['total_entries'] ?? 0}
File Size: ${_logStats['file_size_mb'] ?? 0} MB
Log File Path: ${_logStats['file_path'] ?? 'Unknown'}
Last Modified: ${_formatLastModified()}

Log Level Breakdown:
${(_logStats['level_counts'] as Map<String, dynamic>? ?? {}).entries.map((e) => '${e.key}: ${e.value}').join('\n')}

Generated at: ${DateTime.now().toIso8601String()}
''';

      await Clipboard.setData(ClipboardData(text: statsText));

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Statistics copied to clipboard'),
            backgroundColor: Colors.green,
          ),
        );
      }
    } catch (e) {
      await AppLogger.error('DebugPanel', 'Failed to copy stats', e);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Failed to copy statistics'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }
}
