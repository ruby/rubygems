# Testing with another Ruby

The versions that CI uses are in `.github/workflows/rubygems.yml` and `.github/workflows/bundler.yml`.

## Prepare the gems

1. Put the `bin` directory of the Ruby and of a scratch `GEM_HOME` first on `PATH`, and isolate the environment as described in the skill.
2. Install rdoc and the rake version locked in `tool/bundler/dev_gems.rb.lock` with `gem install`. `bin/rake` needs both, and an isolated `GEM_PATH` hides bundled copies.
3. Run `ruby bin/rake dev:deps`. For Bundler specs, also run `ruby bin/rake spec:deps`.
4. Run the tests with `ruby bin/test-unit <file>` or `ruby bin/rspec <file>`.

Do not use `bin/rake setup` for this. It can rewrite the lockfiles in `tool/bundler/`. Check `git status` afterwards and drop lockfile changes that you did not intend.

A prerelease Ruby may lack a precompiled native gem that a tool needs. Run that tool with a released Ruby. The specs for content-addressed gems are also skipped on a prerelease Ruby.

## Bundler with the RubyGems shipped with Ruby

`RGV=system bin/rspec <file>` runs the `bundle` commands of the spec on the RubyGems that comes with the Ruby. `RGV=v4.0.0` does the same with a RubyGems tag, which must be a version that the Ruby supports. The spec process itself still uses this checkout.

## Differences to expect

- **Exception messages**: CRuby adds ` @ rb_sysopen - <path>` to `Errno` messages. JRuby and TruffleRuby do not. Do not parse them.
- **`File.realpath`**: JRuby and TruffleRuby can collapse `..` before they resolve a symlink, so the result can differ from CRuby.
- **`MatchData#byteoffset`**: JRuby 10.1 can raise a `NullPointerException` when the pattern has no group.
- **Special mode bits**: macOS drops setuid, setgid and sticky bits when a file is created. Linux keeps them. Confirm on Linux that such a test fails without the fix.
- **json before 2.7.3** (Ruby 3.2 and 3.3): `JSON.parse` changes the encoding of an unfrozen binary string that you pass to it.
- **`RUBY_BOX=1`**: one CI job sets it, and Ruby then prints an experimental warning to stderr. Pass `ignore_stderr: true` to `assert_separately`.
