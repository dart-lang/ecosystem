## 0.13.2-wip

- Align `publish` dry-run warning handling with `dart-lang/setup-dart`'s
  `publish.yml` workflow: detect `ignore-warnings: true` from `.github/workflows/`
  and pass `--ignore-warnings` to `dart pub publish --dry-run` instead of
  ignoring all dry-run failures when the `publish-ignore-warnings` PR label is
  present.

- Bump `dependency_validator` to 5.1.1 (`82f5c8ce1c32d926a9609020d56e2d7b61c6e586`)
  so the `unused-dependencies` check treats `hook/` as a public directory,
  ignores nested packages, and supports workspace globs.
- Check breaking changes against the target version for prerelease (`-wip`)
  versions instead of passing `--no-ignore-prerelease` to `dart_apitool`.
- Accept an empty `check`, `warn_on` or `fail_on` list in `bin/health.dart`,
  which `health.yaml` passes for an empty input such as `warn_on: ""`,
  instead of failing with `"" is not an allowed value`
  ([#303](https://github.com/dart-lang/ecosystem/issues/303)).
- Only require changelog entries in the `changelog` health check when public API
  changes are detected by `dart_apitool` (`#457`).
- Bump `dart_apitool` so the `breaking` check handles Dart 3.13 shorthand
  factory constructors.
- Resolve `dartExecutable` in `Health` via `package:cli_util` (`^0.6.0`) instead of shelling out to `which -a dart`.
- Add `publish` health check to report package publishing readiness and release links in `health.yaml`.
- Deprecate `Firehose.validate()`, `Firehose.publish()`, the `firehose` CLI
  executable (`bin/firehose.dart`), and `.github/workflows/publish.yaml` in
  favor of the `publish` health check and `dart-lang/setup-dart`'s
  `publish.yml` workflow.
- Print the links to create GitHub releases at the end of the `publish.yaml`
  validation log so they are available when the PR comment can't be written.
- Group the `publish.yaml` log output into collapsible sections for package
  discovery, each package's validation, and the PR comment.
- Search the file system for packages at most once per `Repository`. This
  stops the validation log from repeating `Found package at ...` lines for
  every package.
- Fail `Firehose.verify` when a PR modifies files in a package whose `pubspec.yaml`
  version is already published on `pub.dev` without bumping to `-wip`.
- Verify that `CHANGELOG.md` updates in PRs modify the top version section,
  anchor the `pubspec.yaml` changelog check to the package root (`#405`), and
  stop requiring changelog entries for `README.md` edits.
- Support `use-flutter` option in `groundskeeper` workflow to allow tidying Flutter packages.
- Log full `dart_apitool` failure output to the workflow log instead of dumping
  multi-line stack traces into the PR health comment Markdown table.
- Document Zizmor compatibility and ignore syntax for `post_summaries.yaml`.
- Update `post_summaries.yaml` to resolve PR numbers for fork workflow runs via
  commit SHA, and verify comment authorship when checking `commentId`.
- Update `dependency_validator` pinned commit hash to `52f142e104371eab25d56cafef127ee53b715d22`,
  enabling support for newer Dart syntax and analyzer 14 (e.g. `{@example}` doc directives).
- Update existing publishing PR comments with accurate status when packages are
  no longer ready to publish (e.g. when updated to `-wip`).
- Add `delete` command to `firehose:comment` executable.
- Condense PR package publishing table to show only packages affected by the PR,
  packages ready to publish, and errors, summarizing unaffected WIP and published
  packages.
- Remove 3rd-party Coveralls action and `upload_coverage` input from health workflows.
- Add `--tag-prefix` option to `firehose` and `tag-prefix` input to `publish.yaml` to allow configuring the release tag prefix (defaults to `'v'`).
- Add `--tag_prefix` option to `firehose:health` and `tag_prefix` input to `health.yaml` for the `publish` health check, and log release links at the end of the `publish` health check output.
- Run `pub get` before `dart format` in `groundskeeper`.
- Add `groundskeeper` executable to format and fix packages.
- Add parameter to `locatePackages` to allow locating all packages with `publish_to: none`.
- Inlined GitHub comment management into `firehose` as a first-class executable.
- Skip changelog and breaking changes checks for unpublished packages.
- Echo any error output from dependencies task on failure
  (avoids silent failures).
- Give clear output when packages need a changelog update.
- Support `%YEAR%` wildcard in the license check string.
- Explicitly ignore `.dart_tool` directory in the license check.
- Improve detection of generated files in the license check.
- Fix the default value for `license_test_string` in the health workflow.
- Fix web coverage reporting and coverage aggregation.
- Improve and clarify readme documentation.
- Add description for the table 'Package publishing'.
- Simplify `groundskeeper` workflow
- Fix recognition of `-wip` endings.

## 0.13.1

- Fix an issue with a nullable neededVersion
- Use the git diff of the local branch when running locally.

## 0.13.0

- Make the PR health output less verbose by collapsing warnings by default.
- Bump dart_apitool to fix errors with equal types being reported as different.
- Give comment files in health work.
- Don't ignore workspace pubspecs.
- Fix bug to use default health.yaml names.
- Add check for unused dependencies.
- Make license customizable.
- Allow health checks to be run locally.

## 0.12.0

- Make the location of the health.yaml workflow configurable.

## 0.11.0

- Bump dart_apitool which can now report leak locations.

## 0.10.5

- Bump dart_apitool to work with non-published dev dependencies.

## 0.10.4

- Don't fail publish validations from Pub's pre-release package warning (see
  https://github.com/dart-lang/pub/issues/3807).

## 0.10.3

- Fix dart_apitool invocation in pub workspaces.

## 0.10.2

- Don't check licenses of generated files in PR health workflow.
- Add generalized ignore-per-checks to health workflow.
- Update dart_apitool version in health workflow.
- Print detailed info about the leaked APIs to stdout in the workflow.

## 0.10.1

- Small fixes to the PR health checker.

## 0.10.0

- Remove the `version` pubspec checks (these largely duplicate the feedback
  provided by publishing automation).
- Set minimum SDK version to `3.5.0` because of the `dart_apitool` dependency.
- Run health workflow on all packages if it is changed.
- Specify Flutter packages in the repo, to only have a single workflow file.
- Compare to last published version in breaking check.

## 0.9.3

- Do not check Dart SDK in PR Health breaking check.

## 0.9.2

- Improve formatting of the github workflow summary comments so they use less
  vertical space.

## 0.9.1

- Support packages nested under a 'workspace' root package.

## 0.9.0

- Add `leaking` check to the health workflow.

## 0.8.0

- Only check text files for do not submit strings.

## 0.7.0

- Add `ignore-packages` flag to the publish workflow.

## 0.6.1

- Add `ignore` flags to the health workflow.

## 0.6.0

- Make the health workflow testable with golden tests.

## 0.5.3

- Allow experiments to be enabled for Dart.

## 0.5.2

- Also run health workflows on bot PRs.
- Fix coverage handling on monorepos.

## 0.5.1

- Fix comment ID serialization to disk.

## 0.5.0

- Split health checks in individual workflows.

## 0.4.2

- Get needed version from `dart_apitool` in PR health checks.

## 0.4.1

- Ensure that packages are listed in lexical order.
- Require the latest `package:http`.
- Delay Github requests by a small delay to avoid http errors.

## 0.4.0

- Switch to using `package:github`.
- Check for `DO_NOT${'_'}SUBMIT` strings in the PR description.

## 0.3.33

- Retry calls to pub.dev API.

## 0.3.32

- Fix an issue validating pre-release git publishing tags (#176).

## 0.3.31

- Add PR Health checks for breaking changes.
- Add PR Health checks for `DO_NOT${'_'}SUBMIT` strings.

## 0.3.30

- Improve support for `-dev` and `-wip` package versions.

## 0.3.29

- Fix an issue rendering longer changelogs (#170).

## 0.3.28

- Fix [#156](https://github.com/dart-lang/ecosystem/issues/156).

## 0.3.27

- Fix Flutter support.

## 0.3.26

- Add support for Flutter package auto-publishing, fixing [#154](https://github.com/dart-lang/ecosystem/issues/154).

## 0.3.25

- Switch to pub.dev API in `package:firehose`.

## 0.3.24

- Fix [#137](https://github.com/dart-lang/ecosystem/issues/137).

## 0.3.23

- Tweak PR health workflow.
- Shorten some text in the markdown summary table.

## 0.3.22

- Add docs for the new `environment` input to the publish action.
- Add coverage for web tests.

## 0.3.21

- Allow empty coverage in PR health checks.

## 0.3.20

- Cache file contents and parsed data in `ChangeLog` class.
- Add code coverage to checks.
- Fix [#125](https://github.com/dart-lang/ecosystem/issues/125).

## 0.3.19

- Clean-up and optimizations.
- Stop depending on `package:collection` now that SDK 3.0.0 has `firstOrNull`.

## 0.3.18

- Add Github workflow for PR health.
- Refactorings to health workflow.
- Require Dart `3.0.0`.

## 0.3.17

- Correctly parse pre-release versions from the CHANGELOG.

## 0.3.16

- More robust version checking, now more diverse changelog formats are accepted.

## 0.3.15

- Make publish tags link to the new release page for that tag, with
  pre-populated fields.

## 0.3.14

- Require Dart `2.19.0`.
- Adjust docs for the recommended tag format to use to trigger publishing
  (support semver release versions, not pre-release versions).
- Support using a `publish-ignore-warnings` label to ignore `dart pub publish`
  dry-run validation failures.
- Update the recommended publish.yaml file to listen for label changes on PRs
  (`types: ...`).

## 0.3.13

- Added the ability to specify the version of the SDK to use for publishing.

## 0.3.12

- Don't have issues creating PR comments fail the job.
- Write a github workflow summary of the publishing status.
- Handle un-publishable packages without a `version`.

## 0.3.11

- Add additional console logging when we encounter GitHub API errors.

## 0.3.10

- Fixed an exception that occurred when no CHANGELOG.md file was present.

## 0.3.9

- Update the 'publishable' PR comment to use a markdown table.

## 0.3.8

- Updated the pubspec `repository` field to reflect the new source location.

## 0.3.7+1

- Fix an issue in the `.github/workflows/publish.yaml` workflow file.

## 0.3.7

- Provide feedback about publishing status as PR comments.

## 0.3.6+1

- Fix an issue with mono-repo tag formats (we should be expecting
  `package_name-v1.2.3`).

## 0.3.6

- Introduce a reusable workflow (`.github/workflows/publish.yaml`).

## 0.3.5

- Improve pub dry run validation.
- Check if the package version is already published.

## 0.3.4

- Run `dart pub publish --dry-run` for non pre-release packages.

## 0.3.3

- Refactor changelog validation.
- No longer just validate packages with changed files.

## 0.3.2+1

- Update the documentation in the readme.

## 0.3.2

- Change the publishing logic to require git tags to publish (`v1.2.3` or for
  mono-repos, `foobar_v1.2.3`).

## 0.3.1

- Adjust the 'no changelog entry' message to indicate the label to apply to
  skip the check.

## 0.3.0+3

- Version rev to re-trigger publishing.

## 0.3.0+2

- Adjust the trigger criteria for publishes.

## 0.3.0+1

- Fixes to the publish workflow.

## 0.3.0

- Updates to the tool to support the new Pub features around publishing from
  GitHub Actions.

## 0.2.2

- Documentation fix.

## 0.2.1

- Update documentation text.

## 0.2.0

- Added a option to not publish pre-release packages; auto-publishing will only
  happen for stable (`'1.2.3'`) or build releases (`'1.2.3+foo'`).
- Add a pub executable - `firehose`.
- Update package documentation.

## 0.2.0-dev.1

- Adjusted how github labels are passing into the script.
- Added additional tests.

## 0.2.0-dev.0

- Added support for publishing packages from GitHub Actions.
- Create a git tag after a successful publish.

## 0.1.0

- Added support for verifying packages from PR branches.
