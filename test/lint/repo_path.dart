import 'package:path/path.dart' as p;

String repoPath(String path, [p.Context? host]) {
  final context = host ?? p.context;
  return p.posix.joinAll(context.split(context.relative(path)));
}
