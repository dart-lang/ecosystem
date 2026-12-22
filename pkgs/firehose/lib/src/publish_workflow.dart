// Copyright (c) 2026, the Dart project authors.  Please see the AUTHORS file
// for details. All rights reserved. Use of this source code is governed by a
// BSD-style license that can be found in the LICENSE file.

import 'dart:io';

import 'package:path/path.dart' as path;
import 'package:yaml/yaml.dart' as yaml;

import 'repo.dart';

const _setupDartPublishPrefix =
    'dart-lang/setup-dart/.github/workflows/publish.yml@';

/// Returns whether a GitHub Actions workflow calling
/// `dart-lang/setup-dart/.github/workflows/publish.yml` for [package] sets
/// `ignore-warnings: true`.
bool publishWorkflowIgnoresWarnings(Repository repo, Package package) {
  final workflowsDir = Directory(
    path.join(repo.baseDirectory.path, '.github', 'workflows'),
  );
  if (!workflowsDir.existsSync()) return false;

  final packageRelDir = _normalizePosixPath(
    path.relative(package.directory.path, from: repo.baseDirectory.path),
  );

  bool? exactMatch;
  bool? dynamicMatch;

  final files = workflowsDir.listSync().whereType<File>().toList()
    ..sort((a, b) => a.path.compareTo(b.path));

  for (final file in files) {
    final ext = path.extension(file.path).toLowerCase();
    if (ext != '.yaml' && ext != '.yml') continue;

    final Object? doc;
    try {
      doc = yaml.loadYaml(file.readAsStringSync());
    } on yaml.YamlException {
      continue;
    }
    if (doc is! Map) continue;

    final jobs = doc['jobs'];
    if (jobs is! Map) continue;

    for (final job in jobs.values) {
      if (job is! Map) continue;
      final uses = job['uses'];
      if (uses is! String || !uses.startsWith(_setupDartPublishPrefix)) {
        continue;
      }

      final withInputs = job['with'];
      if (withInputs is Map && withInputs['test-run'] == true) {
        continue;
      }

      final workingDir = withInputs is Map
          ? (withInputs['working-directory']?.toString() ?? '.')
          : '.';
      final ignoresWarnings =
          withInputs is Map && withInputs['ignore-warnings'] == true;

      if (workingDir.contains(r'${{')) {
        dynamicMatch = (dynamicMatch ?? false) || ignoresWarnings;
        continue;
      }

      final resolvedDir = _normalizePosixPath(
        workingDir.replaceAll('{package}', package.name),
      );
      if (resolvedDir == packageRelDir) {
        exactMatch = (exactMatch ?? false) || ignoresWarnings;
      }
    }
  }

  return exactMatch ?? dynamicMatch ?? false;
}

String _normalizePosixPath(String raw) =>
    path.posix.normalize(raw.replaceAll(r'\', '/'));
