// Copyright (c) 2023, the Dart project authors.  Please see the AUTHORS file
// for details. All rights reserved. Use of this source code is governed by a
// BSD-style license that can be found in the LICENSE file.

import 'dart:io';

import 'package:args/args.dart';
import 'package:firehose/firehose.dart';
import 'package:glob/glob.dart';

const helpFlag = 'help';
const validateFlag = 'validate';
const publishFlag = 'publish';
const useFlutterFlag = 'use-flutter';
const tagPrefixOption = 'tag-prefix';

void main(List<String> arguments) async {
  final argParser = _createArgs();
  try {
    final argResults = argParser.parse(arguments);

    if (argResults[helpFlag] as bool) {
      _usage(argParser);
      return;
    }

    final validate = argResults[validateFlag] as bool;
    final publish = argResults[publishFlag] as bool;
    final useFlutter = argResults[useFlutterFlag] as bool;
    final tagPrefix = argResults[tagPrefixOption] as String;
    final ignoredPackages = (argResults['ignore-packages'] as List<String>)
        .where((pattern) => pattern.isNotEmpty)
        .map((pattern) => Glob(pattern, recursive: true))
        .toList();

    if (!validate && !publish) {
      _usage(argParser,
          error: 'Error: one of --validate or --publish must be specified.');
      exitCode = 1;
      return;
    }

    final github = GithubApi();
    if (publish && !github.inGithubContext) {
      _usage(argParser,
          error: 'Error: --publish can only be executed from within a GitHub '
              'action.');
      exitCode = 1;
      return;
    }

    if (Platform.environment['FIREHOSE_DEPRECATION_WARNED'] != '1') {
      const message = 'dart-lang/ecosystem/.github/workflows/publish.yaml and '
          'the `firehose` CLI are deprecated. Migrate PR validation to the '
          "'publish' check in dart-lang/ecosystem/.github/workflows/health.yaml "
          'and tag-triggered publishing to '
          'dart-lang/setup-dart/.github/workflows/publish.yml '
          '(see https://github.com/dart-lang/ecosystem/tree/main/pkgs/firehose#publishing).';
      if (github.inGithubContext) {
        print('::warning title=Deprecated workflow::$message');
      } else {
        stderr.writeln('Warning: $message');
      }
    }

    final firehose = Firehose(
      Directory.current,
      useFlutter,
      ignoredPackages,
      tagPrefix: tagPrefix,
    );

    if (validate) {
      // Retained temporarily for unmigrated publish.yaml callers (#478).
      // ignore: deprecated_member_use_from_same_package
      await firehose.validate();
    } else if (publish) {
      // Retained temporarily for unmigrated publish.yaml callers (#478).
      // ignore: deprecated_member_use_from_same_package
      await firehose.publish();
    }
  } on ArgParserException catch (e) {
    _usage(argParser, error: e.message);
    exitCode = 1;
    return;
  }
}

void _usage(ArgParser argParser, {String? error}) {
  if (error != null) {
    stderr.writeln(error);
    stderr.writeln();
  }

  print('usage: dart bin/firehose.dart <options>');
  print('');
  print(argParser.usage);
}

ArgParser _createArgs() => ArgParser()
  ..addFlag(
    helpFlag,
    abbr: 'h',
    negatable: false,
    help: 'Print tool help.',
  )
  ..addFlag(
    validateFlag,
    negatable: false,
    help: 'Validate packages and indicate whether --publish would publish '
        'anything.',
  )
  ..addFlag(
    publishFlag,
    negatable: false,
    help: 'Publish any changed packages.',
  )
  ..addFlag(
    useFlutterFlag,
    negatable: true,
    help: 'Whether this is a Flutter project.',
  )
  ..addOption(
    tagPrefixOption,
    defaultsTo: 'v',
    help: 'The tag prefix to expect and generate (e.g. "v" or "").',
  )
  ..addMultiOption(
    'ignore-packages',
    help: 'Which packages to ignore.',
  );
