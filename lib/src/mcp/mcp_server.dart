import 'dart:async';
import 'dart:convert';
import 'dart:io';

import '../version.dart';
import 'mcp_tool_contract.dart';
import 'mcp_tool_registry.dart' deferred as tool_registry;

/// Self-contained stdio JSON-RPC 2.0 MCP server for `cleanforge_cli`.
class McpServer {
  /// Creates an [McpServer] with injectable [input] and [output] streams for
  /// deterministic testing.
  McpServer({
    Stream<List<int>>? input,
    IOSink? output,
    McpToolHandler? registry,
  })  : _input = input ?? stdin,
        _output = output ?? stdout,
        _registry = registry;

  /// Supported Model Context Protocol version.
  static const String protocolVersion = '2024-11-05';

  final Stream<List<int>> _input;
  final IOSink _output;
  McpToolHandler? _registry;

  /// Runs the newline-delimited JSON-RPC 2.0 read/dispatch loop until [input]
  /// closes.
  Future<void> serve() async {
    final lines =
        _input.transform(utf8.decoder).transform(const LineSplitter());

    await for (final line in lines) {
      final trimmed = line.trim();
      if (trimmed.isEmpty) continue;

      final response = await _handleLine(trimmed);
      if (response != null) {
        _output.writeln(jsonEncode(response));
        await _output.flush();
      }
    }
  }

  Future<Map<String, dynamic>?> _handleLine(String line) async {
    final Object? decoded;
    try {
      decoded = jsonDecode(line);
    } catch (_) {
      return _errorResponse(
        id: null,
        code: -32700,
        message: 'Parse error: invalid JSON.',
      );
    }

    if (decoded is! Map<String, dynamic>) {
      return _errorResponse(
        id: null,
        code: -32600,
        message: 'Invalid Request: expected JSON object.',
      );
    }

    final id = decoded['id'];
    final method = decoded['method'];
    if (method is! String || method.isEmpty) {
      if (id == null) return null;
      return _errorResponse(
        id: id,
        code: -32600,
        message: 'Invalid Request: missing "method".',
      );
    }

    // Notifications (no `id`) must not receive a JSON-RPC response.
    if (!decoded.containsKey('id') || id == null) {
      return null;
    }

    final rawParams = decoded['params'];
    final params = rawParams is Map<String, dynamic>
        ? rawParams
        : const <String, dynamic>{};

    switch (method) {
      case 'initialize':
        return _resultResponse(
          id: id,
          result: <String, dynamic>{
            'protocolVersion': protocolVersion,
            'capabilities': <String, dynamic>{
              'tools': <String, dynamic>{},
            },
            'serverInfo': <String, dynamic>{
              'name': 'cleanforge_cli',
              'version': packageVersion,
            },
          },
        );

      case 'ping':
        return _resultResponse(
          id: id,
          result: const <String, dynamic>{},
        );

      case 'tools/list':
        final registry = await _loadRegistry();
        return _resultResponse(
          id: id,
          result: <String, dynamic>{
            'tools': registry.toolSchemas,
          },
        );

      case 'tools/call':
        final toolName = params['name'];
        if (toolName is! String || toolName.isEmpty) {
          return _errorResponse(
            id: id,
            code: -32602,
            message: 'Invalid params: "name" is required for tools/call.',
          );
        }

        final rawArgs = params['arguments'];
        final toolArgs = rawArgs is Map<String, dynamic>
            ? rawArgs
            : const <String, dynamic>{};

        try {
          final registry = await _loadRegistry();
          final text = await registry.callTool(toolName, toolArgs);
          return _resultResponse(
            id: id,
            result: <String, dynamic>{
              'content': <Map<String, dynamic>>[
                <String, dynamic>{
                  'type': 'text',
                  'text': text,
                },
              ],
              'isError': false,
            },
          );
        } on McpToolException catch (e) {
          return _resultResponse(
            id: id,
            result: <String, dynamic>{
              'content': <Map<String, dynamic>>[
                <String, dynamic>{
                  'type': 'text',
                  'text': e.message,
                },
              ],
              'isError': true,
            },
          );
        } catch (e) {
          return _resultResponse(
            id: id,
            result: <String, dynamic>{
              'content': <Map<String, dynamic>>[
                <String, dynamic>{
                  'type': 'text',
                  'text': 'Tool execution error: $e',
                },
              ],
              'isError': true,
            },
          );
        }

      default:
        return _errorResponse(
          id: id,
          code: -32601,
          message: 'Method not found: $method',
        );
    }
  }

  Future<McpToolHandler> _loadRegistry() async {
    await tool_registry.loadLibrary();
    return _registry ??= tool_registry.McpToolRegistry();
  }

  Map<String, dynamic> _resultResponse({
    required Object id,
    required Map<String, dynamic> result,
  }) {
    return <String, dynamic>{
      'jsonrpc': '2.0',
      'id': id,
      'result': result,
    };
  }

  Map<String, dynamic> _errorResponse({
    required Object? id,
    required int code,
    required String message,
  }) {
    return <String, dynamic>{
      'jsonrpc': '2.0',
      'id': id,
      'error': <String, dynamic>{
        'code': code,
        'message': message,
      },
    };
  }
}
