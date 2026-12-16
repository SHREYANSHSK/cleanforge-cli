/// Exception thrown when an MCP tool invocation fails validation or execution.
class McpToolException implements Exception {
  /// Creates an [McpToolException].
  const McpToolException(this.message);

  /// Human-readable error message returned in `tools/call` with `isError: true`.
  final String message;

  @override
  String toString() => message;
}

/// Operations required by the MCP transport to expose and invoke tools.
abstract interface class McpToolHandler {
  /// JSON Schema definitions exposed by `tools/list`.
  List<Map<String, dynamic>> get toolSchemas;

  /// Executes a tool by name with its decoded JSON arguments.
  Future<String> callTool(String name, Map<String, dynamic> arguments);
}
