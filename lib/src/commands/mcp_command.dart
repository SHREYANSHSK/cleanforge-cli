import 'package:args/command_runner.dart';
import 'package:mason_logger/mason_logger.dart';

import '../mcp/mcp_server.dart';

/// {@template mcp_command}
/// `cleanforge mcp` command that starts the stdio JSON-RPC 2.0 MCP server.
/// {@endtemplate}
class McpCommand extends Command<int> {
  /// {@macro mcp_command}
  McpCommand({McpServer? server}) : _server = server;

  final McpServer? _server;

  @override
  String get name => 'mcp';

  @override
  String get description =>
      'Start the CleanForge stdio JSON-RPC 2.0 MCP server for AI IDEs.';

  @override
  String get invocation => 'cleanforge mcp';

  @override
  Future<int> run() async {
    final server = _server ?? McpServer();
    await server.serve();
    return ExitCode.success.code;
  }
}
