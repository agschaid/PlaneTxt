import 'package:args/command_runner.dart';
import 'package:planetxt_core/planetxt_core.dart';

/// Prints the version of PlaneTxt, as the core carries it.
class VersionCommand extends Command<int> {
  @override
  final String name = 'version';

  @override
  final String description = 'Print the version of PlaneTxt.';

  @override
  Future<int> run() async {
    print('planetxt-cli $planetxtVersion');
    return 0;
  }
}
