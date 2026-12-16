import 'package:args/command_runner.dart';
import 'package:mason_logger/mason_logger.dart';

import '../mcp/mcp_config_installer.dart';
import '../mcp/mcp_server.dart';
import 'mcp_install_command.dart';

/// {@template mcp_command}
/// `cleanforge mcp` command that starts the stdio JSON-RPC 2.0 MCP server,
/// and registers `cleanforge mcp install` for configuring AI IDEs and CLIs.
/// {@endtemplate}
class McpCommand extends Command<int> {
  /// {@macro mcp_command}
  McpCommand({
    McpServer? server,
    Logger? logger,
    McpConfigInstaller? installer,
  }) : _server = server {
    addSubcommand(
      McpInstallCommand(
        logger: logger ?? Logger(),
        installer: installer,
      ),
    );
  }

  final McpServer? _server;

  @override
  String get name => 'mcp';

  @override
  String get description =>
      'Start the CleanForge stdio JSON-RPC 2.0 MCP server or install IDE configs.';

  @override
  String get invocation => 'cleanforge mcp [install]';

  @override
  Future<int> run() async {
    final server = _server ?? McpServer();
    await server.serve();
    return ExitCode.success.code;
  }
}
