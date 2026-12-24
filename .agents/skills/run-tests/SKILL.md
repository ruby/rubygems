---
name: run-tests
description: Reproduce RubyGems and Bundler behavior from this checkout in isolation, and run its tests and linters. Use before running bin/rake test, bin/test-unit or bin/rspec, when trying a command from a bug report, and when a test fails for an unclear reason.
---

# Run tests

`doc/GETTING_STARTED.md` has the setup and the basic commands. This skill covers isolation, choosing tests, and results that mislead.

## Reproduce in isolation

Work in a scratch directory and point every user-level location at it. Set these before Ruby starts.

```bash
scratch=$(mktemp -d)
export BUNDLE_USER_CONFIG=/dev/null BUNDLE_USER_HOME="$scratch/bundle"
export GEM_HOME="$scratch/gems" GEM_PATH="$scratch/gems" GEM_SPEC_CACHE="$scratch/specs"
unset RUBYOPT BUNDLE_USER_CACHE BUNDLE_USER_PLUGIN
```

Then run the checkout from there by absolute path.

```bash
ruby -I "$repo/lib" "$repo/exe/gem" install rack
ruby -I "$repo/lib" "$repo/exe/bundle" install
```

- Without `-I`, Ruby loads its own copy of RubyGems and your change has no effect.
- A command that reads an API key, such as `gem signin`, needs more. Set `HOME` to a scratch directory and unset `XDG_CONFIG_HOME`, `XDG_DATA_HOME`, `XDG_CACHE_HOME`, `XDG_STATE_HOME`, `GEM_HOST_API_KEY`, `RUBYGEMS_HOST`, `RUBYGEMS_CREDENTIAL_STORE` and `GEMRC`. Otherwise the real credentials can be used.
- `bundler/inline` drops `BUNDLE_*` variables other than `BUNDLE_COOLDOWN` and the `BUNDLE_USER_HOME`, `BUNDLE_USER_CACHE`, `BUNDLE_USER_CONFIG` and `BUNDLE_USER_PLUGIN` locations. For other settings, unset `BUNDLE_USER_CONFIG` and `BUNDLE_USER_HOME`, set `HOME` to a scratch directory, and write settings to `.bundle/config` there or in the working directory.
- Use a separate scratch directory for each Ruby version.
- Record `ruby -v`. Child processes must find the same `ruby` first on `PATH`.

## Choose the tests

| Purpose | Command |
| --- | --- |
| One RubyGems test file | `bin/test-unit test/rubygems/test_deprecate.rb` |
| One RubyGems test | `bin/test-unit test/rubygems/test_deprecate.rb -n /test_default/` |
| One Bundler spec file | `bin/rspec spec/commands/update_spec.rb` |
| Several Bundler spec files | `bin/parallel_rspec spec/install` |
| Style | `bin/rake rubocop` |
| Repository checks | `bin/rake quality:check` |
| All linters of CI | `bin/rake lint` |

- A name, tag or file glob that matches nothing fails the run. Still read the number of tests that ran, because a pattern can match fewer tests than you meant, and a RubyGems test file that defines no tests on the current platform passes.
- `bin/rake test TEST=<file>` takes one path or one glob. Write `TESTOPTS=--name=/pattern/`, because `-n /pattern/` is split at the space.
- RSpec ignores the exclusion filters when you pass `-e`. An example tagged `rubygems:` or `realworld:` then runs even where it should be skipped.
- Before starting a Bundler spec, make sure that no other spec process uses this checkout. Do not edit `lib/` or `spec/` while one runs, because each example loads `lib/` again in child processes.
- Run the related file first and a wider set once at the end.
- `codespell`, which `bin/rake lint` runs, also checks strings in tests.

## Look at a line or a value

`rdbg --batch` prints values without editing the code and never waits for input. `doc/DEBUGGING.md` has the commands.

- A misspelled method name only prints `(pending)` and exits 0.
- It sees only the process it starts, not the child processes of `bin/rake test` or a Bundler spec.
- It activates gems of its own, so do not use it to study activation or load time.

## More

- [references/traps.md](references/traps.md): failures that do not come from your change, and tests that pass without proving anything.
- [references/ruby-versions.md](references/ruby-versions.md): testing with another Ruby version or implementation.
