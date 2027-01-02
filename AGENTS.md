# AGENTS.md

RubyGems (`lib/rubygems/`, tested in `test/`) and Bundler (`lib/bundler/`, tested in `spec/`) share this repository. Both run on test-unit. The specs in `spec/` look like RSpec, but `spec/support/example_group.rb` and `spec/support/expect.rb` provide the parts of its syntax that they use, and the RSpec gems are not installed. There is no root `Gemfile`. Run `bin/rake setup` instead of `bundle install`. Contributor documentation is in `CONTRIBUTING.md` and `doc/`.

## Before you start

Read "Your Responsibility as a Contributor" in `CONTRIBUTING.md`. Unless the user is a maintainer, do not prepare a pull request that only fixes an issue someone else reported, and confirm that they ran into the problem or need the feature themselves.

## Skills

Skills for this repository are in `.agents/skills/`. If your tool did not load them, read the `SKILL.md` before you start the task:

- `run-tests`: reproduce a problem, or run the tests and linters.
- `create-pr`: write a commit message or a pull request.
- `update-docs`: change a command, an option, a setting or a man page.

## Protect the user's environment

- Reproduce problems with `BUNDLE_USER_CONFIG=/dev/null`, a scratch `GEM_HOME` and a scratch working directory.
- Do not run `bundle config set`, `gem update --system`, `gem push`, `gem yank` or `gem owner` while testing.

## Check your change

- Run the related test file.
- Run `bin/rubocop` once on the Ruby files you changed when the change is finished, not before every commit. `bin/rake rubocop:setup` installs it.
- Run `bin/rake lint` before you open a pull request. It runs the linters of CI and lists the ones that failed at the end.
- Confirm that a regression test fails without the fix.
- Do not weaken or delete a test to make it pass.
- Never run two Bundler spec processes in one checkout. They share `tmp/`.

## Keep the change small

- Do not edit version numbers or `CHANGELOG.md`.
- Do not edit files under `vendor/` by hand.
- Edit the `.ronn` source of a man page, not the generated file.
- Run `bin/rake update_manifest` after adding or removing a file that ships in the gem.
- Match the comment density of the surrounding file.

## Security

Read `SECURITY.md` first. Never describe a suspected vulnerability in a public issue or pull request.
