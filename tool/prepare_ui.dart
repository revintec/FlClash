import 'dart:io';

Future<void> main() async {
  final ui = Directory.fromUri(Platform.script.resolve('../plugins/prism_ui/'));
  if (FileSystemEntity.typeSync(ui.uri.resolve('.git').toFilePath()) ==
      FileSystemEntityType.notFound) {
    stderr.writeln(
      'Initialize plugins/prism_ui with git submodule update --init --recursive.',
    );
    exitCode = 1;
    return;
  }

  Future<ProcessResult> apply(List<String> options) => Process.run('git', [
    'apply',
    ...options,
    '../patches/sidebar-badge.patch',
  ], workingDirectory: ui.path);
  Future<bool> alreadyApplied() async =>
      (await apply(['--reverse', '--check'])).exitCode == 0;
  if (await alreadyApplied()) return;

  final result = await apply([]);
  if (result.exitCode != 0 && !await alreadyApplied()) {
    stderr.write(result.stderr);
    exitCode = result.exitCode;
  }
}
