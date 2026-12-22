// Copyright (c) 2024, the Dart project authors.  Please see the AUTHORS file
// for details. All rights reserved. Use of this source code is governed by a
// BSD-style license that can be found in the LICENSE file.

import 'dart:io';

import 'package:cli_util/cli_util.dart' as cli_util;
import 'package:firehose/src/github.dart';
import 'package:firehose/src/health/health.dart';
import 'package:firehose/src/local_github_api.dart';
import 'package:firehose/src/repo.dart';
import 'package:path/path.dart' as p;
import 'package:pub_semver/pub_semver.dart';
import 'package:test/test.dart';

Future<void> main() async {
  late final Directory directory;
  late final LocalGithubApi Function(List<GitFile> additional) fakeGithubApi;

  setUpAll(() async {
    directory = Directory(p.join('test_data', 'test_repo'));
    fakeGithubApi =
        (List<GitFile> additional) => LocalGithubApi(prLabels: [], files: [
              GitFile(
                'pkgs/package1/bin/package1.dart',
                FileStatus.modified,
                directory,
              ),
              GitFile(
                'pkgs/package2/lib/anotherLib.dart',
                FileStatus.added,
                directory,
              ),
              GitFile(
                'pkgs/package2/someImage.png',
                FileStatus.added,
                directory,
              ),
              GitFile(
                'pkgs/package5/lib/src/package5_base.dart',
                FileStatus.modified,
                directory,
              ),
              GitFile(
                'pkgs/package5/pubspec.yaml',
                FileStatus.modified,
                directory,
              ),
              ...additional
            ]);

    await Process.run('dart', [
      'pub',
      'global',
      'activate',
      '-sgit',
      'https://github.com/bmw-tech/dart_apitool.git',
      '--git-ref',
      dart_apitoolHash,
    ]);
    await Process.run('dart', ['pub', 'global', 'activate', 'coverage']);
  });

  for (final check in Check.values) {
    test(
      'Check health workflow "${check.displayName}" against golden files',
      () async => await checkGolden(
        check,
        fakeGithubApi([]),
        directory,
      ),
      timeout: const Timeout(Duration(minutes: 2)),
    );

    test(
      'Check health workflow "${check.displayName}" against golden files '
      'with health.yaml changed itself',
      () async => await checkGolden(
          check,
          fakeGithubApi([
            GitFile(
              '.github/workflows/my_health.yaml',
              FileStatus.added,
              directory,
            ),
          ]),
          directory,
          suffix: '_healthchanged'),
      timeout: const Timeout(Duration(minutes: 2)),
    );
  }

  test('Ignore license test', () async {
    await checkGolden(
      Check.license,
      fakeGithubApi([]),
      directory,
      suffix: '_ignore_license',
      ignoreFor: {
        Check.license: ['pkgs/package3/**']
      },
    );
  });

  test(
    'Ignore packages test',
    () async {
      for (final check in Check.values) {
        await checkGolden(
          check,
          fakeGithubApi([]),
          directory,
          suffix: '_ignore_package',
          ignoredPackage: ['pkgs/package1'],
        );
      }
    },
    timeout: const Timeout(Duration(minutes: 2)),
  );

  test('BreakingChange.toMarkdownRow sanitizes newlines and pipes', () {
    final change = BreakingChange(
      level: BreakingLevel.breaking,
      oldVersion: Version(0, 0, 0),
      newVersion: Version.parse('0.3.2-wip'),
      neededVersion: null,
      versionIsFine: false,
      explanation: 'Error line 1\nError line 2 | with pipe\r\nError line 3',
    );
    final row = change.toMarkdownRow();
    expect(row, isNot(contains('\n')));
    expect(row, isNot(contains('\r')));
    expect(
      row,
      'Breaking|0.0.0|0.3.2-wip|'
      r'Error line 1 Error line 2 \| with pipe Error line 3|'
      ':warning:',
    );
  });

  test('Health resolves dartExecutable via package:cli_util', () {
    final health = FakeHealth(
      directory,
      Check.license,
      [],
      [],
      false,
      [],
      const {},
      [],
      fakeGithubApi([]),
      [],
    );
    expect(health.dartExecutable, cli_util.dartExecutable);
  });

  test('Publish check respects custom tagPrefix', () async {
    final singlePkgDir = Directory.systemTemp.createTempSync();
    addTearDown(() => singlePkgDir.deleteSync(recursive: true));
    File(p.join(singlePkgDir.path, 'pubspec.yaml')).writeAsStringSync('''
name: single_pkg
description: A test package.
version: 99.0.0
repository: https://github.com/test_owner/test_repo
environment:
  sdk: ^3.0.0
''');
    File(p.join(singlePkgDir.path, 'CHANGELOG.md')).writeAsStringSync('''
## 99.0.0

- Initial release.
''');
    File(p.join(singlePkgDir.path, 'LICENSE'))
        .writeAsStringSync('BSD 3-Clause License');
    final workflowFile =
        File(p.join(singlePkgDir.path, '.github', 'workflows', 'publish.yaml'))
          ..createSync(recursive: true);
    workflowFile.writeAsStringSync('''
name: Publish
on:
  push:
    tags: [ 'v[0-9]+.[0-9]+.[0-9]+' ]
jobs:
  publish:
    uses: dart-lang/setup-dart/.github/workflows/publish.yml@v1
    with:
      ignore-warnings: true
''');

    final commentPath = p.join(singlePkgDir.path, 'comment_publish.md');
    final logs = <String>[];
    await FakeHealth(
      singlePkgDir,
      Check.publish,
      [],
      [],
      false,
      [],
      const {},
      [],
      LocalGithubApi(
        prLabels: [],
        files: [
          GitFile('pubspec.yaml', FileStatus.modified, singlePkgDir),
        ],
      ),
      [],
      comment: commentPath,
      tagPrefix: '',
      log: logs.add,
    ).healthCheck();

    final comment = File(commentPath).readAsStringSync();
    expect(comment, contains('[`99.0.0`]'));
    expect(comment, contains('tag=99.0.0'));
    expect(comment, isNot(contains('tag=v99.0.0')));
    expect(
      logs.join('\n'),
      allOf(
        contains('Packages ready to publish:'),
        contains('releases/new?tag=99.0.0'),
      ),
    );
  });

  test('bin/health.dart CLI accepts --tag_prefix', () async {
    final result = await Process.run(
      Platform.resolvedExecutable,
      ['bin/health.dart', '--help'],
    );
    expect(result.exitCode, 0);
    expect(result.stdout, contains('--tag_prefix'));
  });

  test('bin/health.dart CLI accepts empty check lists', () async {
    final result = await Process.run(
      Platform.resolvedExecutable,
      [
        'bin/health.dart',
        '--check',
        '',
        '--warn_on',
        '',
        '--fail_on',
        '',
        '--help'
      ],
    );
    expect(result.exitCode, 0, reason: '${result.stderr}');
    expect(result.stdout, contains('--warn_on'));
  });

  test('bin/health.dart CLI rejects an unknown check', () async {
    final result = await Process.run(
      Platform.resolvedExecutable,
      ['bin/health.dart', '--warn_on', 'license,typo', '--help'],
    );
    expect(result.exitCode, isNot(0));
    expect(
      result.stderr,
      contains('"typo" is not an allowed value for option "--warn_on".'),
    );
  });

  test(
    'Breaking check requires major bump for breaking changes on -wip versions',
    () async {
      final tempDir = Directory.systemTemp.createTempSync();
      addTearDown(() => tempDir.deleteSync(recursive: true));

      final oldPkg = Directory(p.join(tempDir.path, 'old', 'my_pkg'))
        ..createSync(recursive: true);
      File(p.join(oldPkg.path, 'pubspec.yaml')).writeAsStringSync('''
name: my_pkg
description: Test package.
version: 1.0.0
environment:
  sdk: ^3.5.0
''');
      Directory(p.join(oldPkg.path, 'lib')).createSync();
      File(p.join(oldPkg.path, 'lib', 'my_pkg.dart'))
          .writeAsStringSync('void greet() {}\n');

      final newRepo = Directory(p.join(tempDir.path, 'new'))..createSync();
      final newPkg = Directory(p.join(newRepo.path, 'pkgs', 'my_pkg'))
        ..createSync(recursive: true);
      Directory(p.join(newPkg.path, 'lib')).createSync();
      File(p.join(newPkg.path, 'lib', 'my_pkg.dart'))
          .writeAsStringSync('void greet(String name) {}\n');

      Future<String> runBreakingCheck(String version) async {
        File(p.join(newPkg.path, 'pubspec.yaml')).writeAsStringSync('''
name: my_pkg
description: Test package.
version: $version
environment:
  sdk: ^3.5.0
''');
        final commentPath =
            p.join(tempDir.path, 'comment_breaking_$version.md');
        await FakeHealth(
          newRepo,
          Check.breaking,
          [],
          [],
          false,
          [],
          const {},
          [],
          LocalGithubApi(
            prLabels: [],
            files: [
              GitFile(
                'pkgs/my_pkg/lib/my_pkg.dart',
                FileStatus.modified,
                newRepo,
              ),
            ],
          ),
          [],
          comment: commentPath,
          log: printOnFailure,
          currentVersionOfPackage: (_) => oldPkg.path,
        ).healthCheck();
        return File(commentPath).readAsStringSync();
      }

      final minorWipComment = await runBreakingCheck('1.1.0-wip');
      expect(minorWipComment,
          contains('<strong>Breaking changes</strong> :warning:'));
      expect(minorWipComment,
          contains('|my_pkg|Breaking|1.0.0|1.1.0-wip|**2.0.0**'));
      expect(minorWipComment, contains('|:warning:|'));

      final majorWipComment = await runBreakingCheck('2.0.0-wip');
      expect(majorWipComment,
          contains('<strong>Breaking changes</strong> :heavy_check_mark:'));
      expect(
          majorWipComment,
          contains(
              '|my_pkg|Breaking|1.0.0|2.0.0-wip|2.0.0|:heavy_check_mark:|'));
    },
    timeout: const Timeout(Duration(minutes: 2)),
  );
}

Future<void> checkGolden(
  Check check,
  LocalGithubApi fakeGithubApi,
  Directory directory, {
  String suffix = '',
  Map<Check, List<String>> ignoreFor = const {},
  List<String> ignoredPackage = const [],
  List<String> flutterPackages = const [],
}) async {
  final tempDir = Directory.systemTemp.createTempSync();
  addTearDown(() => tempDir.deleteSync(recursive: true));
  final commentPath = p.join(tempDir.path, 'comment_${check.displayName}.md');
  await FakeHealth(
    directory,
    check,
    [],
    [],
    false,
    ignoredPackage,
    ignoreFor,
    [],
    fakeGithubApi,
    flutterPackages,
    base: Directory(p.join('test_data', 'base_test_repo')),
    comment: commentPath,
    log: printOnFailure,
  ).healthCheck();
  final comment = await File(commentPath).readAsString();
  final goldenFile = File(
      p.join('test_data', 'golden', 'comment_${check.displayName}$suffix.md'));
  if (Platform.environment['RESET_GOLDEN'] == '1') {
    goldenFile.writeAsStringSync(comment);
  } else {
    expect(comment, goldenFile.readAsStringSync());
  }
}

class FakeHealth extends Health {
  final String Function(Package)? _currentVersionOfPackage;

  FakeHealth(
    super.directory,
    super.check,
    super.warnOn,
    super.failOn,
    super.coverageweb,
    super.ignoredPackages,
    super.ignoredLicense,
    super.experiments,
    super.github,
    super.flutterPackages, {
    super.base,
    super.comment,
    super.tagPrefix,
    super.log,
    String Function(Package)? currentVersionOfPackage,
  })  : _currentVersionOfPackage = currentVersionOfPackage,
        super(healthYamlNames: {'my_health.yaml'});

  @override
  String getCurrentVersionOfPackage(Package package) =>
      _currentVersionOfPackage?.call(package) ??
      p.join('../base_test_repo/pkgs', package.name);

  @override
  Future<bool> isPublished(Package package) async => true;
}
