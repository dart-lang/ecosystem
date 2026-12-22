// Copyright (c) 2026, the Dart project authors.  Please see the AUTHORS file
// for details. All rights reserved. Use of this source code is governed by a
// BSD-style license that can be found in the LICENSE file.

@TestOn('vm')
library;

import 'dart:io';

import 'package:firehose/src/publish_workflow.dart';
import 'package:firehose/src/repo.dart';
import 'package:path/path.dart' as p;
import 'package:test/test.dart';

void main() {
  late Directory tempDir;

  setUp(() {
    tempDir = Directory.systemTemp.createTempSync('publish_workflow_test_');
  });

  tearDown(() {
    tempDir.deleteSync(recursive: true);
  });

  Package createPackage(String relDir, String name) {
    final pkgDir =
        relDir == '.' ? tempDir : Directory(p.join(tempDir.path, relDir))
          ..createSync(recursive: true);
    File(p.join(pkgDir.path, 'pubspec.yaml')).writeAsStringSync('''
name: $name
version: 1.0.0
environment:
  sdk: ^3.0.0
''');
    return Package(pkgDir, Repository(tempDir));
  }

  void writeWorkflow(String fileName, String content) {
    final file = File(p.join(tempDir.path, '.github', 'workflows', fileName))
      ..createSync(recursive: true);
    file.writeAsStringSync(content);
  }

  group('publishWorkflowIgnoresWarnings', () {
    test('returns false when .github/workflows does not exist', () {
      final pkg = createPackage('.', 'my_pkg');
      expect(publishWorkflowIgnoresWarnings(Repository(tempDir), pkg), isFalse);
    });

    test('detects single-package workflow with omitted working-directory', () {
      final pkg = createPackage('.', 'my_pkg');
      writeWorkflow('publish.yaml', '''
name: Publish
jobs:
  publish:
    uses: dart-lang/setup-dart/.github/workflows/publish.yml@v1.9.0
    with:
      use-flutter: false
      ignore-warnings: true
''');
      expect(publishWorkflowIgnoresWarnings(Repository(tempDir), pkg), isTrue);
    });

    test('returns false when ignore-warnings is omitted or false', () {
      final pkg = createPackage('.', 'my_pkg');
      writeWorkflow('publish.yaml', '''
name: Publish
jobs:
  publish:
    uses: dart-lang/setup-dart/.github/workflows/publish.yml@v1.9.0
    with:
      use-flutter: false
''');
      expect(publishWorkflowIgnoresWarnings(Repository(tempDir), pkg), isFalse);

      writeWorkflow('publish.yaml', '''
name: Publish
jobs:
  publish:
    uses: dart-lang/setup-dart/.github/workflows/publish.yml@v1.9.0
    with:
      ignore-warnings: false
''');
      expect(publishWorkflowIgnoresWarnings(Repository(tempDir), pkg), isFalse);
    });

    test('matches per-package monorepo workflows individually', () {
      final pkgA = createPackage('pkgs/pkg_a', 'pkg_a');
      final pkgB = createPackage('pkgs/pkg_b', 'pkg_b');
      writeWorkflow('publish_pkg_a.yaml', '''
name: Publish pkg_a
jobs:
  publish:
    uses: dart-lang/setup-dart/.github/workflows/publish.yml@cee4e449
    with:
      working-directory: ./pkgs/pkg_a/
      ignore-warnings: true
''');
      writeWorkflow('publish_pkg_b.yaml', '''
name: Publish pkg_b
jobs:
  publish:
    uses: dart-lang/setup-dart/.github/workflows/publish.yml@cee4e449
    with:
      working-directory: pkgs/pkg_b
''');

      final repo = Repository(tempDir);
      expect(publishWorkflowIgnoresWarnings(repo, pkgA), isTrue);
      expect(publishWorkflowIgnoresWarnings(repo, pkgB), isFalse);
    });

    test('expands {package} placeholder in working-directory', () {
      final pkgInPkgs = createPackage('pkgs/intl4x', 'intl4x');
      final pkgElsewhere = createPackage('tools/helper', 'helper');
      writeWorkflow('publish.yml', '''
name: Publish
jobs:
  publish:
    uses: dart-lang/setup-dart/.github/workflows/publish.yml@v1
    with:
      working-directory: pkgs/{package}
      ignore-warnings: true
''');

      final repo = Repository(tempDir);
      expect(publishWorkflowIgnoresWarnings(repo, pkgInPkgs), isTrue);
      expect(publishWorkflowIgnoresWarnings(repo, pkgElsewhere), isFalse);
    });

    test('handles dynamic working-directory expressions and exact overrides',
        () {
      final pkgA = createPackage('pkgs/pkg_a', 'pkg_a');
      final pkgB = createPackage('pkgs/pkg_b', 'pkg_b');
      writeWorkflow('publish.yaml', '''
name: Publish
jobs:
  publish:
    uses: dart-lang/setup-dart/.github/workflows/publish.yml@v1
    with:
      working-directory: \${{ needs.package.outputs.directory }}
      ignore-warnings: true
''');
      writeWorkflow('publish_pkg_b.yaml', '''
name: Publish pkg_b
jobs:
  publish:
    uses: dart-lang/setup-dart/.github/workflows/publish.yml@v1
    with:
      working-directory: pkgs/pkg_b
      ignore-warnings: false
''');

      final repo = Repository(tempDir);
      expect(publishWorkflowIgnoresWarnings(repo, pkgA), isTrue);
      expect(publishWorkflowIgnoresWarnings(repo, pkgB), isFalse);
    });

    test('ignores test-run jobs, other workflows, and malformed YAML', () {
      final pkg = createPackage('.', 'my_pkg');
      writeWorkflow('test_publish.yaml', '''
name: Test Publish
jobs:
  publish:
    uses: dart-lang/setup-dart/.github/workflows/publish.yml@v1
    with:
      ignore-warnings: true
      test-run: true
''');
      writeWorkflow('other.yaml', '''
name: Other
jobs:
  ci:
    uses: dart-lang/ecosystem/.github/workflows/health.yaml@main
    with:
      ignore-warnings: true
''');
      writeWorkflow('broken.yaml', ':::not valid yaml[[[');

      expect(publishWorkflowIgnoresWarnings(Repository(tempDir), pkg), isFalse);
    });
  });
}
