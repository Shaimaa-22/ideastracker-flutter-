import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:flutter_markdown/flutter_markdown.dart';
import 'package:fluttertoast/fluttertoast.dart';
import '../../view_models/idea_viewmodel.dart';
import '../../services/ai_service.dart';
import '../../utils/app_theme.dart';
import 'package:record/record.dart';
import 'package:path_provider/path_provider.dart';
import 'package:permission_handler/permission_handler.dart';

class IdeaEntryPage extends StatefulWidget {
  const IdeaEntryPage({super.key});

  @override
  State<IdeaEntryPage> createState() => _IdeaEntryPageState();
}

class _IdeaEntryPageState extends State<IdeaEntryPage> {
  final TextEditingController _controller = TextEditingController();
  bool _isEnhancing = false;
  int _characterCount = 0;

  bool _isChatbotOpen = false;
  final TextEditingController _chatbotInputController = TextEditingController();
  final List<Map<String, String>> _chatMessages = [];
  bool _isChatbotTyping = false;
  final ScrollController _chatScrollController = ScrollController();

  final AudioRecorder _audioRecorder = AudioRecorder();
  bool _isRecording = false;
  bool _isTranscribing = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        Provider.of<IdeaViewModel>(context, listen: false).loadIdeas();
      }
    });
    _controller.addListener(_updateCharacterCount);

    _chatMessages.add({
      "role": "system",
      "content":
          "You are a creative idea assistant. Your ONLY job is to help the user brainstorm, expand, refine, or develop their IDEAS only. Do not change the topic or start small talk. Always stay focused on the user's idea. If the idea is unclear, ask relevant questions to clarify it before continuing.",
    });
    _chatMessages.add({
      "role": "bot",
      "content":
          "Hi there! I'm your AI idea assistant. Share your ideas with me, and I'll help you refine and develop them.",
    });
  }

  void _updateCharacterCount() {
    setState(() {
      _characterCount = _controller.text.length;
    });
  }

  void _showSuccessToast(String message) {
    Fluttertoast.showToast(
      msg: message,
      toastLength: Toast.LENGTH_SHORT,
      gravity: ToastGravity.BOTTOM,
      backgroundColor: Colors.green,
      textColor: Colors.white,
      fontSize: 16.0,
    );
  }

  void _showErrorToast(String message) {
    Fluttertoast.showToast(
      msg: message,
      toastLength: Toast.LENGTH_SHORT,
      gravity: ToastGravity.BOTTOM,
      backgroundColor: Colors.red,
      textColor: Colors.white,
      fontSize: 16.0,
    );
  }

  void _showInfoToast(String message) {
    Fluttertoast.showToast(
      msg: message,
      toastLength: Toast.LENGTH_SHORT,
      gravity: ToastGravity.BOTTOM,
      backgroundColor: Colors.blue,
      textColor: Colors.white,
      fontSize: 16.0,
    );
  }

  void _enhanceWithAI() async {
    final originalText = _controller.text.trim();
    if (originalText.isEmpty) {
      if (mounted) {
        _showErrorToast('Please add some text to enhance');
      }
      return;
    }

    setState(() {
      _isEnhancing = true;
      _chatMessages.add({
        "role": "user",
        "content": "My idea: $originalText",
      });
      _isChatbotOpen = true;
      _isChatbotTyping = true;
    });

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_chatScrollController.hasClients) {
        _chatScrollController.animateTo(
          _chatScrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });

    try {
      final enhancedText = await AIService.enhanceIdea(originalText);
      if (mounted) {
        setState(() {
          _isEnhancing = false;
          _chatMessages.add({
            "role": "bot",
            "content":
                "Here's an enhanced version of your idea:\n$enhancedText",
          });
          _isChatbotTyping = false;
        });

        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (_chatScrollController.hasClients) {
            _chatScrollController.animateTo(
              _chatScrollController.position.maxScrollExtent,
              duration: const Duration(milliseconds: 300),
              curve: Curves.easeOut,
            );
          }
        });

        _showSuccessToast('Idea enhanced with AI suggestions!');
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isEnhancing = false;
          _chatMessages.add({
            "role": "bot",
            "content": "Error enhancing idea: $e",
          });
          _isChatbotTyping = false;
        });

        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (_chatScrollController.hasClients) {
            _chatScrollController.animateTo(
              _chatScrollController.position.maxScrollExtent,
              duration: const Duration(milliseconds: 300),
              curve: Curves.easeOut,
            );
          }
        });

        _showErrorToast('Error enhancing idea: $e');
      }
    }
  }

  void _generateMindMap() async {
    if (_controller.text.trim().isEmpty) {
      if (mounted) {
        _showErrorToast('Please add some text to create a mind map');
      }
      return;
    }

    _showInfoToast('Generating mind map...');

    String mindMapMarkdown = 'Generating mind map...';
    if (!mounted) return;
    final theme = Theme.of(context);

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) => AlertDialog(
        shape: RoundedRectangleBorder(
            borderRadius:
                BorderRadius.circular(AppTheme.radiusLg)),
        title: const Row(
          children: [
            Icon(Icons.account_tree, color: Colors.blue),
            SizedBox(width: AppTheme.spacingSm),
            Text('Mind Map Generated'),
          ],
        ),
        content: StatefulBuilder(
          builder: (BuildContext context, StateSetter setStateInDialog) {
            return Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  height: 300,
                  width: double.infinity,
                  decoration: BoxDecoration(
                    color: theme.cardColor,
                    borderRadius: BorderRadius.circular(AppTheme.radiusMd),
                    border: Border.all(color: Colors.grey.shade300),
                  ),
                  child: mindMapMarkdown == 'Generating mind map...'
                      ? Center(
                          child: CircularProgressIndicator(
                            color: theme.colorScheme.primary,
                          ),
                        )
                      : SingleChildScrollView(
                          child: MarkdownBody(
                            data: mindMapMarkdown,
                            styleSheet: MarkdownStyleSheet(
                              h1: theme.textTheme.headlineSmall,
                              h2: theme.textTheme.titleLarge,
                              listBullet: theme.textTheme.bodyLarge,
                              p: theme.textTheme.bodyMedium,
                            ),
                          ),
                        ),
                ),
                const SizedBox(height: AppTheme.spacingMd),
                Text(
                  mindMapMarkdown == 'Generating mind map...'
                      ? 'Your idea is being structured into a visual mind map...'
                      : 'Your idea has been structured into a visual mind map with connected concepts and relationships.',
                  textAlign: TextAlign.center,
                ),
              ],
            );
          },
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Close'),
          ),
        ],
      ),
    );

    try {
      final generatedMap =
          await AIService.generateMindMap(_controller.text.trim());
      if (mounted) {
        setState(() {
          mindMapMarkdown = generatedMap;
        });
        Navigator.pop(context);
        _showMindMapDialog(context, generatedMap);
        _showSuccessToast('Mind map generated successfully!');
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          mindMapMarkdown = 'Error generating mind map: $e';
        });
        Navigator.pop(context);
        _showErrorToast('Error generating mind map: $e');
      }
    }
  }

  void _showMindMapDialog(BuildContext context, String markdown) {
    final theme = Theme.of(context);
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(
            borderRadius:
                BorderRadius.circular(AppTheme.radiusLg)), // More rounded
        title: const Row(
          children: [
            Icon(Icons.account_tree, color: Colors.blue),
            SizedBox(width: AppTheme.spacingSm),
            Text('Mind Map Generated'),
          ],
        ),
        content: Container(
          height: 300,
          width: double.infinity,
          decoration: BoxDecoration(
            color: theme.cardColor,
            borderRadius:
                BorderRadius.circular(AppTheme.radiusMd), // More rounded
            border: Border.all(color: Colors.grey.shade300),
          ),
          child: SingleChildScrollView(
            child: MarkdownBody(
              data: markdown,
              styleSheet: MarkdownStyleSheet(
                h1: theme.textTheme.headlineSmall,
                h2: theme.textTheme.titleLarge,
                listBullet: theme.textTheme.bodyLarge,
                p: theme.textTheme.bodyMedium,
              ),
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  void _toggleChatbotVisibility() {
    setState(() {
      _isChatbotOpen = !_isChatbotOpen;
      if (_isChatbotOpen) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (_chatScrollController.hasClients) {
            _chatScrollController.animateTo(
              _chatScrollController.position.maxScrollExtent,
              duration: const Duration(milliseconds: 300),
              curve: Curves.easeOut,
            );
          }
        });
      }
    });
  }

  void _sendChatMessage() async {
    final userMessage = _chatbotInputController.text.trim();
    if (userMessage.isEmpty) return;

    setState(() {
      _chatMessages.add({"role": "user", "content": userMessage});
      _chatbotInputController.clear();
      _isChatbotTyping = true;
    });

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_chatScrollController.hasClients) {
        _chatScrollController.animateTo(
          _chatScrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });

    try {
      final apiChatHistory = _chatMessages.map((msg) {
        return {
          "role": msg["role"] == "bot" ? "assistant" : msg["role"]!,
          "content": msg["content"]!
        };
      }).toList();

      final botResponse = await AIService.getChatbotResponse(apiChatHistory);
      if (mounted) {
        setState(() {
          _chatMessages.add({"role": "bot", "content": botResponse});
          _isChatbotTyping = false;
        });

        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (_chatScrollController.hasClients) {
            _chatScrollController.animateTo(
              _chatScrollController.position.maxScrollExtent,
              duration: const Duration(milliseconds: 300),
              curve: Curves.easeOut,
            );
          }
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _chatMessages.add({
            "role": "bot",
            "content": "Sorry, something went wrong. Please try again."
          });
          _isChatbotTyping = false;
        });

        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (_chatScrollController.hasClients) {
            _chatScrollController.animateTo(
              _chatScrollController.position.maxScrollExtent,
              duration: const Duration(milliseconds: 300),
              curve: Curves.easeOut,
            );
          }
        });

        _showErrorToast('Failed to get AI response. Please try again.');
      }
    }
  }

  void _resetChat() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Reset Conversation?'),
        content: const Text('Are you sure you want to clear the chat history?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              setState(() {
                _chatMessages.clear();
                _chatMessages.add({
                  "role": "system",
                  "content":
                      "You are a creative idea assistant. Your ONLY job is to help the user brainstorm, expand, refine, or develop their IDEAS only. Do not change the topic or start small talk. Always stay focused on the user's idea. If the idea is unclear, ask relevant questions to clarify it before continuing.",
                });
                _chatMessages.add({
                  "role": "bot",
                  "content":
                      "Hi there! I'm your AI idea assistant. Share your ideas with me, and I'll help you refine and develop them.",
                });
              });
              Navigator.pop(context);
              _showSuccessToast('Chat reset successfully!');
            },
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            child: const Text('Reset'),
          ),
        ],
      ),
    );
  }

  Future<void> _startRecording() async {
    if (await Permission.microphone.request().isGranted) {
      try {
        final dir = await getTemporaryDirectory();
        final path =
            '${dir.path}/voice_${DateTime.now().millisecondsSinceEpoch}.m4a';
        await _audioRecorder.start(
          const RecordConfig(encoder: AudioEncoder.aacLc),
          path: path,
        );
        setState(() {
          _isRecording = true;
        });
        if (mounted) {
          _showSuccessToast('Recording started...');
        }
      } catch (e) {
        if (mounted) {
          _showErrorToast('Failed to start recording: $e');
        }
      }
    } else {
      if (mounted) {
        _showErrorToast('Microphone permission denied');
      }
    }
  }

  Future<void> _stopRecordingAndTranscribe() async {
    try {
      final path = await _audioRecorder.stop();
      setState(() {
        _isRecording = false;
        _isTranscribing = true;
      });

      if (path != null) {
        _showInfoToast('Transcribing audio...');
        final transcribedText = await AIService.convertSpeechToText(path);
        if (transcribedText.isNotEmpty) {
          setState(() {
            if (_controller.text.trim().isEmpty) {
              _controller.text = transcribedText;
            } else {
              _controller.text =
                  '${_controller.text.trim()}\n\n$transcribedText';
            }
            _updateCharacterCount();
          });
          if (mounted) {
            _showSuccessToast('Voice transcribed successfully!');
          }
        } else {
          _showErrorToast('No speech detected in recording');
        }
      }
    } catch (e) {
      if (mounted) {
        _showErrorToast('Failed to transcribe audio: $e');
      }
    } finally {
      setState(() {
        _isTranscribing = false;
      });
    }
  }

  @override
  void dispose() {
    _controller.removeListener(_updateCharacterCount);
    _controller.dispose();
    _chatbotInputController.dispose();
    _chatScrollController.dispose();
    _audioRecorder.dispose();
    super.dispose();
  }

  void _submit() async {
    final ideaText = _controller.text.trim();
    if (ideaText.isEmpty) {
      _showErrorToast('Please enter your idea before saving');
      return;
    }

    final ideaViewModel = Provider.of<IdeaViewModel>(context, listen: false);
    await ideaViewModel.submitIdea(ideaText, []);
    if (mounted) {
      if (ideaViewModel.message.contains('successful') ||
          ideaViewModel.message.contains('saved')) {
        _showSuccessToast(ideaViewModel.message);
      } else {
        _showErrorToast(ideaViewModel.message);
      }
      _controller.clear();
      _updateCharacterCount();
    }
  }

  Widget _buildChatBubble(Map<String, String> msg, ThemeData theme) {
    final isUser = msg["role"] == "user";
    return Container(
      margin: const EdgeInsets.only(bottom: AppTheme.spacingMd),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (!isUser)
            CircleAvatar(
              backgroundColor: theme.colorScheme.primary.withValues(alpha: 0.1),
              child: const Icon(Icons.smart_toy, size: 20),
            ),
          if (!isUser) const SizedBox(width: AppTheme.spacingMd),
          Expanded(
            child: Column(
              crossAxisAlignment:
                  isUser ? CrossAxisAlignment.end : CrossAxisAlignment.start,
              children: [
                Container(
                  padding: const EdgeInsets.all(AppTheme.spacingMd),
                  decoration: BoxDecoration(
                    color: isUser
                        ? theme.colorScheme.primary.withValues(alpha: 0.1)
                        : theme.colorScheme.surface,
                    borderRadius: BorderRadius.only(
                      topLeft: const Radius.circular(AppTheme.radiusLg),
                      topRight: const Radius.circular(AppTheme.radiusLg),
                      bottomLeft: Radius.circular(
                          isUser ? AppTheme.radiusLg : AppTheme.radiusSm),
                      bottomRight: Radius.circular(
                          isUser ? AppTheme.radiusSm : AppTheme.radiusLg),
                    ),
                  ),
                  child: Text(
                    msg["content"]!,
                    style: theme.textTheme.bodyMedium,
                  ),
                ),
              ],
            ),
          ),
          if (isUser) const SizedBox(width: AppTheme.spacingMd),
          if (isUser)
            CircleAvatar(
              backgroundColor: theme.colorScheme.primary.withValues(alpha: 0.1),
              child: const Icon(Icons.person, size: 20),
            ),
        ],
      ),
    );
  }

  Widget _buildChatbotUI(ThemeData theme, bool isDesktop) {
    return Container(
      width: isDesktop ? 400 : MediaQuery.of(context).size.width * 0.9,
      height: 500,
      decoration: BoxDecoration(
        color: theme.cardColor,
        borderRadius: BorderRadius.circular(AppTheme.radius2Xl),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.2),
            blurRadius: 20,
            spreadRadius: 2,
          ),
        ],
      ),
      child: Column(
        children: [
          // Header
          Container(
            padding: const EdgeInsets.all(AppTheme.spacingMd),
            decoration: BoxDecoration(
              color: theme.colorScheme.primary,
              borderRadius: const BorderRadius.only(
                topLeft: Radius.circular(AppTheme.radius2Xl),
                topRight: Radius.circular(AppTheme.radius2Xl),
              ),
            ),
            child: Row(
              children: [
                const Icon(Icons.smart_toy, color: Colors.white),
                const SizedBox(width: AppTheme.spacingMd),
                Text(
                  'AI Idea Assistant',
                  style: theme.textTheme.titleMedium?.copyWith(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const Spacer(),
                IconButton(
                  icon: const Icon(Icons.close, color: Colors.white),
                  onPressed: _toggleChatbotVisibility,
                ),
                IconButton(
                  icon: const Icon(Icons.delete, color: Colors.white),
                  onPressed: _resetChat,
                ),
              ],
            ),
          ),
          // Messages
          Expanded(
            child: ListView.builder(
              controller: _chatScrollController,
              padding: const EdgeInsets.all(AppTheme.spacingMd),
              itemCount: _chatMessages.length,
              itemBuilder: (context, index) {
                final msg = _chatMessages[index];
                // Skip system messages
                if (msg["role"] == "system") return const SizedBox.shrink();
                return _buildChatBubble(msg, theme);
              },
            ),
          ),
          // Typing indicator
          if (_isChatbotTyping)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: AppTheme.spacingSm),
              child: Text('Assistant is typing...'),
            ),
          // Input area
          Container(
            padding: const EdgeInsets.all(AppTheme.spacingSm),
            decoration: BoxDecoration(
              border: Border(top: BorderSide(color: theme.dividerColor)),
            ),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _chatbotInputController,
                    decoration: InputDecoration(
                      hintText: "Ask about your idea...",
                      border: OutlineInputBorder(
                        borderRadius:
                            BorderRadius.circular(AppTheme.radiusFull),
                      ),
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: AppTheme.spacingLg,
                        vertical: AppTheme.spacingMd,
                      ),
                    ),
                    onSubmitted: (_) => _sendChatMessage(),
                  ),
                ),
                const SizedBox(width: AppTheme.spacingSm),
                CircleAvatar(
                  backgroundColor: theme.colorScheme.primary,
                  child: IconButton(
                    icon: const Icon(Icons.send, color: Colors.white),
                    onPressed: _sendChatMessage,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final ideaViewModel = Provider.of<IdeaViewModel>(context);
    final theme = Theme.of(context);
    final screenWidth = MediaQuery.of(context).size.width;
    final isDesktop = screenWidth > 768;

    return Scaffold(
      appBar: AppBar(
        title: const Text("Capture Your Idea"),
        elevation: 0,
        actions: [
          Container(
            margin: const EdgeInsets.only(right: AppTheme.spacingMd),
            decoration: BoxDecoration(
              color: theme.colorScheme.surface,
              borderRadius: BorderRadius.circular(AppTheme.radiusMd),
            ),
            child: IconButton(
              icon: const Icon(Icons.refresh_rounded),
              onPressed: () {
                ideaViewModel.loadIdeas();
                _showInfoToast('Refreshing ideas...');
              },
              tooltip: 'Refresh Ideas',
            ),
          ),
        ],
      ),
      body: SafeArea(
        child: Stack(
          children: [
            SingleChildScrollView(
              padding: EdgeInsets.symmetric(
                horizontal:
                    isDesktop ? AppTheme.spacing2Xl : AppTheme.spacingLg,
                vertical: AppTheme.spacingLg,
              ),
              child: Center(
                child: Container(
                  constraints: const BoxConstraints(maxWidth: 600),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Container(
                        padding: const EdgeInsets.all(AppTheme.spacingLg),
                        decoration: BoxDecoration(
                          color: theme.cardColor,
                          borderRadius:
                              BorderRadius.circular(AppTheme.radius2Xl),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.05),
                              blurRadius: 10,
                              offset: const Offset(0, 4),
                            ),
                          ],
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Container(
                              height: 200,
                              padding: const EdgeInsets.all(AppTheme.spacingMd),
                              decoration: BoxDecoration(
                                color: theme.colorScheme.surface
                                    .withValues(alpha: 0.5),
                                borderRadius:
                                    BorderRadius.circular(AppTheme.radiusLg),
                                border: Border.all(
                                  color: theme.colorScheme.outline
                                      .withValues(alpha: 0.3),
                                ),
                              ),
                              child: Column(
                                children: [
                                  Row(
                                    children: [
                                      Text(
                                        'Type or record your idea:',
                                        style:
                                            theme.textTheme.bodySmall?.copyWith(
                                          color: theme.colorScheme.onSurface
                                              .withValues(alpha: 0.7),
                                          fontWeight: FontWeight.w500,
                                        ),
                                      ),
                                      const Spacer(),
                                      Container(
                                        decoration: BoxDecoration(
                                          borderRadius: BorderRadius.circular(
                                              AppTheme.radiusFull),
                                          boxShadow: _isRecording
                                              ? [
                                                  BoxShadow(
                                                    color: Colors.red
                                                        .withValues(alpha: 0.3),
                                                    blurRadius: 8,
                                                    spreadRadius: 2,
                                                  ),
                                                ]
                                              : [],
                                        ),
                                        child: ElevatedButton.icon(
                                          onPressed: _isTranscribing
                                              ? null
                                              : (_isRecording
                                                  ? _stopRecordingAndTranscribe
                                                  : _startRecording),
                                          icon: _isTranscribing
                                              ? const SizedBox(
                                                  width: 16,
                                                  height: 16,
                                                  child:
                                                      CircularProgressIndicator(
                                                          strokeWidth: 2),
                                                )
                                              : Icon(
                                                  _isRecording
                                                      ? Icons.stop
                                                      : Icons.mic,
                                                  size: 18,
                                                  color: _isRecording
                                                      ? Colors.white
                                                      : theme
                                                          .colorScheme.primary,
                                                ),
                                          label: Text(
                                            _isTranscribing
                                                ? 'Transcribing...'
                                                : (_isRecording
                                                    ? 'Stop'
                                                    : 'Record'),
                                            style: TextStyle(
                                              fontSize: 10,
                                              fontWeight: FontWeight.w600,
                                              color: _isRecording
                                                  ? Colors.white
                                                  : theme.colorScheme.primary,
                                            ),
                                          ),
                                          style: ElevatedButton.styleFrom(
                                            backgroundColor: _isRecording
                                                ? Colors.red
                                                : theme.colorScheme.primary
                                                    .withValues(alpha: 0.1),
                                            foregroundColor: _isRecording
                                                ? Colors.white
                                                : theme.colorScheme.primary,
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: AppTheme.spacingMd,
                                              vertical: AppTheme.spacingSm,
                                            ),
                                            shape: RoundedRectangleBorder(
                                              borderRadius:
                                                  BorderRadius.circular(
                                                      AppTheme.radiusFull),
                                            ),
                                            elevation: _isRecording ? 4 : 0,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: AppTheme.spacingSm),
                                  // Text Field
                                  Expanded(
                                    child: TextField(
                                      controller: _controller,
                                      decoration: InputDecoration(
                                        hintText:
                                            "Type your idea here or use the record button above...",
                                        hintStyle: TextStyle(
                                          color: theme.colorScheme.onSurface
                                              .withValues(alpha: 0.6),
                                          fontSize: 16,
                                        ),
                                        border: InputBorder.none,
                                      ),
                                      maxLines: null,
                                      expands: true,
                                      style: theme.textTheme.bodyLarge,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: AppTheme.spacingSm),
                            Text(
                              '$_characterCount characters',
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: theme.colorScheme.onSurface
                                    .withValues(alpha: 0.6),
                              ),
                              textAlign: TextAlign.right,
                            ),
                            const SizedBox(height: AppTheme.spacingLg),
                            Container(
                              decoration: BoxDecoration(
                                borderRadius:
                                    BorderRadius.circular(AppTheme.radiusLg),
                                boxShadow: [
                                  BoxShadow(
                                    color: theme.colorScheme.tertiary
                                        .withValues(alpha: 0.2),
                                    blurRadius: 8,
                                    offset: const Offset(0, 4),
                                  ),
                                ],
                              ),
                              child: ElevatedButton.icon(
                                onPressed: _isEnhancing ? null : _enhanceWithAI,
                                icon: _isEnhancing
                                    ? const SizedBox(
                                        width: 20,
                                        height: 20,
                                        child: CircularProgressIndicator(
                                            strokeWidth: 2),
                                      )
                                    : const Icon(Icons.auto_awesome, size: 20),
                                label: Text(
                                  _isEnhancing
                                      ? 'Enhancing...'
                                      : 'Enhance with AI',
                                  style: const TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: theme.colorScheme.tertiary
                                      .withValues(alpha: 0.1),
                                  foregroundColor: theme.colorScheme.tertiary,
                                  padding: const EdgeInsets.symmetric(
                                      vertical: AppTheme.spacingMd),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(
                                        AppTheme.radiusLg),
                                  ),
                                  elevation: 0,
                                ),
                              ),
                            ),
                            const SizedBox(height: AppTheme.spacingMd),
                            Container(
                              decoration: BoxDecoration(
                                borderRadius:
                                    BorderRadius.circular(AppTheme.radiusLg),
                                boxShadow: [
                                  BoxShadow(
                                    color: theme.colorScheme.secondary
                                        .withValues(alpha: 0.2),
                                    blurRadius: 8,
                                    offset: const Offset(0, 4),
                                  ),
                                ],
                              ),
                              child: ElevatedButton.icon(
                                onPressed: _generateMindMap,
                                icon: const Icon(Icons.account_tree, size: 20),
                                label: const Text(
                                  'Generate Mind Map',
                                  style: TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: theme.colorScheme.secondary
                                      .withValues(alpha: 0.1),
                                  foregroundColor: theme.colorScheme.secondary,
                                  padding: const EdgeInsets.symmetric(
                                      vertical: AppTheme.spacingMd),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(
                                        AppTheme.radiusLg),
                                  ),
                                  elevation: 0,
                                ),
                              ),
                            ),
                            const SizedBox(height: AppTheme.spacingLg),
                            // Save Button
                            Container(
                              decoration: BoxDecoration(
                                borderRadius:
                                    BorderRadius.circular(AppTheme.radiusLg),
                                boxShadow: ideaViewModel.isLoading
                                    ? []
                                    : [
                                        BoxShadow(
                                          color: theme.colorScheme.primary
                                              .withValues(alpha: 0.3),
                                          blurRadius: 8,
                                          offset: const Offset(0, 4),
                                        ),
                                      ],
                              ),
                              child: ElevatedButton.icon(
                                onPressed:
                                    ideaViewModel.isLoading ? null : _submit,
                                icon: ideaViewModel.isLoading
                                    ? const SizedBox(
                                        width: 20,
                                        height: 20,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2,
                                          color: Colors.white,
                                        ),
                                      )
                                    : const Icon(Icons.save_rounded),
                                label: Text(
                                  ideaViewModel.isLoading
                                      ? 'Saving...'
                                      : 'Save Idea',
                                  style: const TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                style: ElevatedButton.styleFrom(
                                  padding: const EdgeInsets.symmetric(
                                      vertical: AppTheme.spacingMd),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(
                                        AppTheme.radiusLg),
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: AppTheme.spacingLg),
                      // Tips Section
                      Container(
                        padding: const EdgeInsets.all(AppTheme.spacingMd),
                        decoration: BoxDecoration(
                          color:
                              theme.colorScheme.surface.withValues(alpha: 0.3),
                          borderRadius:
                              BorderRadius.circular(AppTheme.radiusLg),
                          border: Border.all(
                            color: theme.colorScheme.outline
                                .withValues(alpha: 0.2),
                          ),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Icon(
                                  Icons.tips_and_updates_rounded,
                                  color: theme.colorScheme.primary,
                                  size: 20,
                                ),
                                const SizedBox(width: AppTheme.spacingSm),
                                Text(
                                  'Idea Entry Tips',
                                  style: theme.textTheme.titleSmall?.copyWith(
                                    fontWeight: FontWeight.w600,
                                    color: theme.colorScheme.primary,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: AppTheme.spacingSm),
                            Text(
                              '• Type your ideas directly into the text field\n'
                              '• Use the record button to capture ideas with your voice\n'
                              '• Enhance your ideas with AI suggestions\n'
                              '• Generate visual mind maps for better organization\n'
                              '• Remember to save your ideas!',
                              style: theme.textTheme.bodySmall
                                  ?.copyWith(height: 1.5),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            // Chatbot UI Overlay
            if (_isChatbotOpen)
              Positioned(
                right: isDesktop ? AppTheme.spacing2Xl : AppTheme.spacingMd,
                bottom: isDesktop ? AppTheme.spacing2Xl : AppTheme.spacingMd,
                child: _buildChatbotUI(theme, isDesktop),
              ),
            // Floating Chatbot Icon
            Positioned(
              right: isDesktop ? AppTheme.spacingLg : AppTheme.spacingMd,
              bottom: isDesktop ? AppTheme.spacingLg : AppTheme.spacingMd,
              child: FloatingActionButton(
                onPressed: _toggleChatbotVisibility,
                backgroundColor: theme.colorScheme.primary,
                foregroundColor: Colors.white,
                tooltip:
                    _isChatbotOpen ? 'Close AI Assistant' : 'Open AI Assistant',
                child: Icon(
                    _isChatbotOpen ? Icons.close : Icons.smart_toy_outlined),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
