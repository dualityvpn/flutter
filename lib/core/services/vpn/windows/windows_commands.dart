import 'dart:io';

/// A program with its arguments, run without a shell, so no argument is ever re-parsed.
final class ProcessCommand {
  final String executable;
  final List<String> arguments;

  const ProcessCommand(this.executable, this.arguments);

  @override
  String toString() => [executable, ...arguments].join(' ');

  @override
  bool operator ==(Object other) =>
      other is ProcessCommand &&
      other.executable == executable &&
      other.arguments.length == arguments.length &&
      Iterable.generate(arguments.length).every((i) => other.arguments[i] == arguments[i]);

  @override
  int get hashCode => Object.hash(executable, Object.hashAll(arguments));
}

final class CommandResult {
  final int exitCode;
  final String output;

  const CommandResult(this.exitCode, this.output);

  bool get succeeded => exitCode == 0;
}

/// Runs a [ProcessCommand] and waits for it.
abstract interface class CommandRunner {
  Future<CommandResult> run(ProcessCommand command);
}

final class IoCommandRunner implements CommandRunner {
  /// A command that has not ended by then is ended and counts as failed: no step of the
  /// tunnel may wait on a hung process.
  final Duration timeout;

  const IoCommandRunner({this.timeout = const Duration(seconds: 30)});

  @override
  Future<CommandResult> run(ProcessCommand command) async {
    final Process process;
    try {
      process = await Process.start(command.executable, command.arguments);
    } on ProcessException catch (e) {
      return CommandResult(-1, '$command could not be started: ${e.message}');
    }
    final output = StringBuffer();
    final stdoutDone = process.stdout.transform(systemEncoding.decoder).forEach(output.write);
    final stderrDone = process.stderr.transform(systemEncoding.decoder).forEach(output.write);
    final exitCode = await process.exitCode.timeout(timeout, onTimeout: () {
      process.kill(ProcessSignal.sigkill);
      return -1;
    });
    await Future.wait([stdoutDone, stderrDone]).timeout(const Duration(seconds: 2), onTimeout: () => []);
    if (exitCode == -1 && output.isEmpty) output.write('$command did not end within ${timeout.inSeconds} s');
    return CommandResult(exitCode, output.toString());
  }
}
