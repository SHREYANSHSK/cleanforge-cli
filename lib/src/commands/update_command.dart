import 'package:args/command_runner.dart';
import 'package:mason_logger/mason_logger.dart';
import 'package:pub_updater/pub_updater.dart';

import '../command_runner.dart';
import '../version.dart';

/// {@template update_command}
/// `cleanforge update` command that updates `cleanforge_cli` via `pub_updater`.
/// {@endtemplate}
class UpdateCommand extends Command<int> {
  /// {@macro update_command}
  UpdateCommand({
    required Logger logger,
    PubUpdater? pubUpdater,
  })  : _logger = logger,
        _pubUpdater = pubUpdater ?? PubUpdater();

  final Logger _logger;
  final PubUpdater _pubUpdater;

  @override
  String get name => 'update';

  @override
  String get description =>
      'Update cleanforge_cli to the latest version from pub.dev.';

  @override
  String get invocation => 'cleanforge update';

  @override
  Future<int> run() async {
    final progress = _logger.progress('Checking for updates');

    try {
      final isUpToDate = await _pubUpdater.isUpToDate(
        packageName: packageName,
        currentVersion: packageVersion,
      );

      if (isUpToDate) {
        progress.complete(
          '$packageName is already at the latest version ($packageVersion).',
        );
        return ExitCode.success.code;
      }

      progress.update('Updating $packageName');
      await _pubUpdater.update(packageName: packageName);
      progress.complete('Successfully updated $packageName!');
      return ExitCode.success.code;
    } catch (e, stackTrace) {
      progress.fail('Failed to update $packageName.');
      _logger.err('$e');
      _logger.detail('$stackTrace');
      return ExitCode.software.code;
    }
  }
}
