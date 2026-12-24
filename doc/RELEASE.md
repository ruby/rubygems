# Release

This document is for maintainers. It covers what goes into a release and how to publish one. How often we release is described in the [release policy](../README.md#release-policy), and which versions get fixes in [Policies](POLICIES.md#long-term-support).

## Release guidelines

Breaking changes other than dropping support for old Ruby versions should be avoided whenever possible, but may be included in major releases. In general, breaking changes should include at least one major version (and one year elapsed) with a deprecation warning before the breaking change takes effect.

### User experience guidelines

The experience of using RubyGems and Bundler should not include surprises. If users are surprised, we did something wrong, and we should fix it. There are no user errors, only UX design failures. Warnings should always include actionable instructions to resolve them. Errors should include instructions, helpful references, or other information to help users attempt to debug.

Changing existing behavior is also surprising. If reducing user surprise will result in a backwards-incompatible change, that change should include at least one major version of deprecation warning before the breaking change is made.

### Breaking changes

Bundler cares a lot about preserving compatibility. As a result, changes that break backwards compatibility should (whenever this is possible) include a feature release that is backwards compatible, and issue warnings for all options and behaviors that will change.

We only release major breaking changes when incrementing the _major_ version of Bundler and RubyGems. However, experience shows that almost every single part of Bundler and RubyGems is depended on by someone in ways hard to anticipate. So if we were strict about breaking changes we'd need to hold on from making progress a lot, or continuously increment the major version, emptying "really major" versions from their meaning. Because of this, we also may release "small" breaking changes in minor releases. "Small" here means that we expect them to affect only very few users in rare cases.

## Branches

Since 4.0, RubyGems and Bundler share a version number and are released together from the same stable branch. The branch is named after the minor version, so 4.1.0 and every 4.1.x release come from `4.1`.

Changes on `master` do not reach a stable branch by themselves. They get there only through a patch release.

## Labels, changelog and backports

The release tasks read pull request titles and labels to choose what to backport and to write `CHANGELOG.md`. [Merging a PR](PULL_REQUESTS.md#merging-a-pr) lists the labels. `.changelog.yml` decides what each one does:

- `patch_level_labels` are backported to the latest stable branch.
- `old_stable_labels` are backported to the branch named in `old_stable_branch` and to older ones. A pull request labeled `skip old stable` is left out there.

A pull request without one of these labels is not backported.

A release section groups its entries under a `### RubyGems` and a `### Bundler` heading. The 4.0 branch still keeps a separate `bundler/CHANGELOG.md`, so the reviewer of a 4.0.x release has to check both files.

`prepare_release` uses the tooling and the `.changelog.yml` of the branch you start it from. Start it from an up-to-date `master`, even for an older stable branch.

## Before you start

- Set `GITHUB_RELEASE_PAT` to a [GitHub personal access token](https://docs.github.com/en/authentication/keeping-your-account-and-data-secure/managing-your-personal-access-tokens) with repo permissions. The tasks use it to read and open pull requests.
- Get access to the AWS profile managed by Ruby Central. Only the upload to S3 needs it.
- Make sure that a reviewer of the `rubygems-release` environment on GitHub is available. Publishing waits for their approval.
- Check that every pull request you want in the release has the right labels.

For a security release, also obtain CVE numbers as needed from HackerOne or GitHub, agree on a date with ruby-core so that patches can be backported to older Ruby versions, and avoid Fridays.

## Prepare the release

1. Rehearse with `DRYRUN=1 bin/rake prepare_release[<version>]`. Nothing is pushed, but the local branches stay. Delete `release/<version>` and `cherry_pick_changelogs` before the real run, which otherwise stops with "Release branches already exist". For the first release of a minor or major version, also delete the new local stable branch.
2. Run `bin/rake prepare_release[<version>]`. If a cherry-pick conflicts, it opens a shell where you resolve the conflict. It then bumps the versions, writes the changelog and opens the pull requests.
3. Review the release pull request. To change it, check out `release/<version>`, commit and push. `bin/rake generate_changelog[<version>]` rebuilds the changelog section and discards manual edits to it, so edit the changelog by hand only after the last run. For a 4.0.x release, edit the changelogs by hand instead. The task there uses the older label list of that branch and can add pull requests that were never backported.
4. Merge the release pull request once CI passes.

The pull requests depend on the version:

| Version | Release pull request | Changelog pull request to `master` |
| --- | --- | --- |
| Patch, such as 4.1.5 | To the stable branch, with the backports | Yes, unless `master` already has the same section |
| Minor or major, such as 4.2.0 | To a new stable branch cut from `master` | Yes, unless `master` already has the same section |
| Prerelease, such as 4.2.0.beta1 | To `master` | No, because the release pull request has the changelog |

## Publish the release

Pushing a `v*` tag starts `.github/workflows/release.yml`, which publishes both gems. Do not run `bin/rake release` or `bin/rake bundler:release`. They push the gems from your machine.

1. Tag the merge commit of the release pull request, not the tip of the branch, and push the tag.

   ```bash
   git fetch origin
   git tag v<version> <merge commit>
   git push origin v<version>
   ```

2. Approve the `publish` job. It pushes `rubygems-update` and `bundler` to RubyGems.org with trusted publishing. The workflow then creates one GitHub release for both.
3. Approve the jobs that follow. They draft the announcement in [rubygems/blog](https://github.com/rubygems/blog) and, for a final release on the latest stable branch, update the guides.
4. Upload the packages of the GitHub release to S3, so that they appear on the [download page](https://rubygems.org/pages/download).

   ```bash
   git checkout v<version>
   gh release download v<version> -R ruby/rubygems -D pkg -p '*.tgz' -p '*.zip'
   bin/rake install_release_dependencies
   AWS_PROFILE=<profile> bin/rake upload_to_s3
   ```

5. Merge the announcement, and then the changelog pull request.

If a job fails, rerun it from GitHub Actions. The `publish` job skips a gem that is already on RubyGems.org, but the `github_release` job fails if the release already exists. To check only the build, start the workflow manually. A manual run does not publish.

## Start the next development cycle

After the first release of a minor or major version, open a pull request to `master`:

1. Set the version in `lib/rubygems.rb` and `lib/bundler/version.rb` to the next `.dev` version.
2. Run `bin/rake version:update_locked_bundler`.
3. Move `old_stable_branch` in `.changelog.yml` to the previous stable branch.

After a prerelease, do the first two steps.
