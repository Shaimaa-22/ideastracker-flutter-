import 'dart:convert';
import 'dart:io';
import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:http/http.dart' as http;
import '../utils/logger.dart';

class AIService {
  static const int _maxRetries = 3;
  static const Duration _baseRetryDelay = Duration(seconds: 2);

  static bool _isRetryableError(int statusCode) {
    // Retry on server errors, rate limits, and timeouts
    return statusCode >= 500 || statusCode == 429 || statusCode == 408;
  }

  static Duration _getRetryDelay(int attempt) {
    // Exponential backoff with jitter
    final baseDelay = _baseRetryDelay.inMilliseconds * (1 << (attempt - 1));
    final jitter = (baseDelay * 0.1 * (DateTime.now().millisecond / 1000));
    return Duration(milliseconds: (baseDelay + jitter).round());
  }

  static const String _openaiApiUrl =
      'https://api.openai.com/v1/chat/completions';
  static const String _whisperApiUrl =
      'https://api.openai.com/v1/audio/transcriptions';
  static String? _apiKey;

  static Future<void> _ensureApiKeyLoaded() async {
    if (_apiKey == null) {
      await AppLogger.debug(
          'AIService', 'Loading OpenAI API key from environment');

      if (!dotenv.isInitialized) {
        await AppLogger.debug('AIService', 'Initializing dotenv');
        await dotenv.load(fileName: 'assets/.env');
      }

      _apiKey = dotenv.env['OPENAI_API_KEY'];
      if (_apiKey == null || _apiKey!.isEmpty) {
        await AppLogger.error(
            'AIService', 'OPENAI_API_KEY not found in .env file');
        throw Exception('OPENAI_API_KEY not found in .env file');
      }

      await AppLogger.info('AIService', 'OpenAI API key loaded successfully');
    }
  }

  static Future<String> _callOpenAI(List<Map<String, String>> messages,
      {int maxTokens = 500}) async {
    await AppLogger.debug('AIService', 'Calling OpenAI API', {
      'message_count': messages.length,
      'max_tokens': maxTokens,
    });

    await _ensureApiKeyLoaded();

    Exception? lastException;

    for (int attempt = 1; attempt <= _maxRetries; attempt++) {
      try {
        final requestBody = {
          "model": "gpt-3.5-turbo",
          "messages": messages,
          "temperature": 0.7,
          "max_tokens": maxTokens,
        };

        await AppLogger.debug(
            'AIService', 'Sending request to OpenAI (attempt $attempt)', {
          'url': _openaiApiUrl,
          'model': requestBody['model'],
          'temperature': requestBody['temperature'],
        });

        final response = await http
            .post(
              Uri.parse(_openaiApiUrl),
              headers: {
                'Content-Type': 'application/json',
                'Authorization': 'Bearer $_apiKey',
              },
              body: jsonEncode(requestBody),
            )
            .timeout(
              const Duration(seconds: 30),
              onTimeout: () => throw TimeoutException(
                  'OpenAI API request timeout', const Duration(seconds: 30)),
            );

        await AppLogger.debug(
            'AIService', 'Received OpenAI response (attempt $attempt)', {
          'status_code': response.statusCode,
          'response_length': response.body.length,
        });

        if (response.statusCode == 200) {
          final responseData = jsonDecode(response.body);

          if (responseData['choices'] == null ||
              responseData['choices'].isEmpty) {
            throw Exception('Invalid response format: no choices returned');
          }

          final aiMessage = responseData['choices'][0]['message']['content'];

          if (aiMessage == null || aiMessage.toString().trim().isEmpty) {
            throw Exception('Empty response from OpenAI');
          }

          await AppLogger.info('AIService', 'OpenAI API call successful', {
            'response_length': aiMessage.length,
            'attempt': attempt,
          });

          return aiMessage;
        } else if (response.statusCode == 401) {
          throw Exception('Invalid API key. Please check your OpenAI API key.');
        } else if (response.statusCode == 429) {
          final errorData = jsonDecode(response.body);
          final errorMessage =
              errorData['error']?['message'] ?? 'Rate limit exceeded';

          await AppLogger.warning(
              'AIService', 'Rate limit hit (attempt $attempt)', {
            'status_code': response.statusCode,
            'error_message': errorMessage,
          });

          if (attempt < _maxRetries) {
            final delay = _getRetryDelay(attempt);
            await AppLogger.info('AIService',
                'Retrying after rate limit in ${delay.inSeconds}s');
            await Future.delayed(delay);
            continue;
          }

          throw Exception('Rate limit exceeded: $errorMessage');
        } else if (_isRetryableError(response.statusCode) &&
            attempt < _maxRetries) {
          await AppLogger.warning(
              'AIService', 'Retryable error (attempt $attempt)', {
            'status_code': response.statusCode,
            'response_body': response.body,
          });

          final delay = _getRetryDelay(attempt);
          await Future.delayed(delay);
          continue;
        } else {
          final errorMessage = 'OpenAI API Error: ${response.statusCode}';
          await AppLogger.error('AIService', errorMessage, {
            'status_code': response.statusCode,
            'response_body': response.body,
            'attempt': attempt,
          });

          if (kDebugMode) {
            debugPrint('$errorMessage - ${response.body}');
          }

          throw Exception('$errorMessage - ${response.body}');
        }
      } on TimeoutException catch (e) {
        lastException = e;
        await AppLogger.error(
            'AIService', 'Timeout error (attempt $attempt)', e);

        if (attempt < _maxRetries) {
          await Future.delayed(_getRetryDelay(attempt));
          continue;
        }
      } on SocketException catch (e) {
        lastException = e;
        await AppLogger.error(
            'AIService', 'Network error (attempt $attempt)', e);

        if (attempt < _maxRetries) {
          await Future.delayed(_getRetryDelay(attempt));
          continue;
        }
      } on FormatException catch (e) {
        // JSON parsing errors are not retryable
        await AppLogger.error('AIService', 'JSON parsing error', e);
        throw Exception('Invalid response format from OpenAI: $e');
      } catch (e, stackTrace) {
        lastException = Exception(e.toString());
        await AppLogger.error(
            'AIService', 'Unexpected error (attempt $attempt)', e, stackTrace);

        if (attempt < _maxRetries) {
          await Future.delayed(_getRetryDelay(attempt));
          continue;
        }
      }
    }

    throw lastException ??
        Exception('Failed to get AI response after $_maxRetries attempts');
  }

  static Future<String> generateMindMap(String ideaText) async {
    await AppLogger.info('AIService', 'Generating mind map', {
      'idea_length': ideaText.length,
    });

    final messages = [
      {
        "role": "system",
        "content":
            "Convert the following idea into a clean, clear Markdown-based mind map. Use # for title, - for nodes, and indent children appropriately. Ensure the output is pure Markdown, without any extra conversational text.",
      },
      {
        "role": "user",
        "content": "Create a mind map based on this idea:\n\n$ideaText",
      },
    ];

    try {
      final result = await _callOpenAI(messages, maxTokens: 1000);
      await AppLogger.info('AIService', 'Mind map generated successfully');
      return result;
    } catch (e, stackTrace) {
      await AppLogger.error(
          'AIService', 'Failed to generate mind map', e, stackTrace);
      rethrow;
    }
  }

  static Future<String> enhanceIdea(String ideaText) async {
    await AppLogger.info('AIService', 'Enhancing idea', {
      'idea_length': ideaText.length,
    });

    final messages = [
      {
        "role": "system",
        "content":
            "You are an expert idea enhancer. Review the following idea and provide a detailed analysis including: Key Insights (Problem Statement, Target Audience, Potential Impact), Recommended Actions (numbered list), Success Metrics (bullet points), and Market Opportunity. Format your response clearly and concisely.",
      },
      {
        "role": "user",
        "content": "Enhance this idea:\n\n$ideaText",
      },
    ];

    try {
      final result = await _callOpenAI(messages, maxTokens: 1500);
      await AppLogger.info('AIService', 'Idea enhanced successfully');
      return result;
    } catch (e, stackTrace) {
      await AppLogger.error(
          'AIService', 'Failed to enhance idea', e, stackTrace);
      rethrow;
    }
  }

  static Future<String> getChatbotResponse(
      List<Map<String, String>> chatHistory) async {
    await AppLogger.info('AIService', 'Getting chatbot response', {
      'chat_history_length': chatHistory.length,
    });

    try {
      final result = await _callOpenAI(chatHistory, maxTokens: 500);
      await AppLogger.info(
          'AIService', 'Chatbot response generated successfully');
      return result;
    } catch (e, stackTrace) {
      await AppLogger.error(
          'AIService', 'Failed to get chatbot response', e, stackTrace);
      rethrow;
    }
  }

  static Future<String> convertSpeechToText(String filePath) async {
    await AppLogger.info('AIService', 'Converting speech to text', {
      'file_path': filePath,
    });

    await _ensureApiKeyLoaded();

    // Validate file exists and is readable
    final file = File(filePath);
    if (!await file.exists()) {
      throw Exception('Audio file not found: $filePath');
    }

    final fileSize = await file.length();
    if (fileSize == 0) {
      throw Exception('Audio file is empty: $filePath');
    }

    if (fileSize > 25 * 1024 * 1024) {
      // 25MB limit
      throw Exception(
          'Audio file too large (${(fileSize / 1024 / 1024).toStringAsFixed(1)}MB). Maximum size is 25MB.');
    }

    Exception? lastException;

    for (int attempt = 1; attempt <= _maxRetries; attempt++) {
      try {
        var url = Uri.parse(_whisperApiUrl);
        var request = http.MultipartRequest('POST', url);
        request.headers.addAll({"Authorization": "Bearer $_apiKey"});
        request.fields["model"] = 'whisper-1';
        request.fields["language"] = "en";
        request.files.add(await http.MultipartFile.fromPath('file', filePath));

        await AppLogger.debug('AIService',
            'Sending audio file to Whisper API (attempt $attempt)');

        var response = await request.send().timeout(
              const Duration(minutes: 5), // Longer timeout for file uploads
              onTimeout: () => throw TimeoutException(
                  'Whisper API request timeout', const Duration(minutes: 5)),
            );

        var newResponse = await http.Response.fromStream(response);

        await AppLogger.debug(
            'AIService', 'Received Whisper API response (attempt $attempt)', {
          'status_code': newResponse.statusCode,
          'response_length': newResponse.body.length,
        });

        if (newResponse.statusCode == 200) {
          final responseData = json.decode(newResponse.body);
          final transcribedText = responseData['text']?.toString().trim() ?? '';

          if (transcribedText.isEmpty) {
            throw Exception('No speech detected in audio file');
          }

          await AppLogger.info(
              'AIService', 'Speech to text conversion successful', {
            'transcribed_length': transcribedText.length,
            'attempt': attempt,
          });

          return transcribedText;
        } else if (newResponse.statusCode == 400) {
          final errorData = json.decode(newResponse.body);
          final errorMessage = errorData['error']?['message'] ?? 'Bad request';
          throw Exception('Invalid audio file format: $errorMessage');
        } else if (_isRetryableError(newResponse.statusCode) &&
            attempt < _maxRetries) {
          await AppLogger.warning(
              'AIService', 'Retryable Whisper error (attempt $attempt)', {
            'status_code': newResponse.statusCode,
            'response_body': newResponse.body,
          });

          await Future.delayed(_getRetryDelay(attempt));
          continue;
        } else {
          final errorMessage = 'Whisper API Error: ${newResponse.statusCode}';
          await AppLogger.error('AIService', errorMessage, {
            'status_code': newResponse.statusCode,
            'response_body': newResponse.body,
            'attempt': attempt,
          });

          if (kDebugMode) {
            debugPrint('$errorMessage - ${newResponse.body}');
          }

          throw Exception('$errorMessage - ${newResponse.body}');
        }
      } on TimeoutException catch (e) {
        lastException = e;
        await AppLogger.error('AIService',
            'Timeout converting speech to text (attempt $attempt)', e);

        if (attempt < _maxRetries) {
          await Future.delayed(_getRetryDelay(attempt));
          continue;
        }
      } on SocketException catch (e) {
        lastException = e;
        await AppLogger.error('AIService',
            'Network error converting speech to text (attempt $attempt)', e);

        if (attempt < _maxRetries) {
          await Future.delayed(_getRetryDelay(attempt));
          continue;
        }
      } catch (e, stackTrace) {
        lastException = Exception(e.toString());
        await AppLogger.error(
            'AIService',
            'Unexpected error converting speech to text (attempt $attempt)',
            e,
            stackTrace);

        if (attempt < _maxRetries) {
          await Future.delayed(_getRetryDelay(attempt));
          continue;
        }
      }
    }

    throw lastException ??
        Exception(
            'Failed to convert speech to text after $_maxRetries attempts');
  }
}
