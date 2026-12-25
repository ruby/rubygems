# Traps

When a failure looks unrelated, run the same file on an unmodified `master` in another checkout before you change anything.

## Bundler specs

- **An old Bundler in `tmp/`**: if a spec behaves as if your change were missing, list `tmp/gems/pristine_system/**/bundler-*`. A leftover copy with a higher version wins over the current one. Remove `tmp/gems/pristine_system`, which the suite builds again.
- **The wrong Ruby in child processes**: specs start `ruby`, `rspec` and `rake` from `PATH`. A version manager shim can pick another Ruby, and the errors then look like missing methods. Put the `bin` directory of the intended Ruby first on `PATH`.
- **Artifice loads default gems first**: the fake servers under `spec/support/artifice/` load `digest`, `fileutils`, `time` and others before Bundler runs. A spec for a conflict with a default gem can therefore pass without the fix. Use a `file://` source and `artifice: nil`.
- **`simulate_platform`** changes the platform of gems, not `RUBY_ENGINE`. It does not turn on `platforms :jruby` in a Gemfile.
- **`build_repo2` called again** keeps the gems that are already in the repository.

## RubyGems tests

- **The first `require` inside a test**: `Gem::TestCase#setup` points `GEM_HOME` at an empty directory, so a library that is first required inside a test may not be found. Require it at the top of the test file.
- **`coverage/` grows** with every run. If the tests pass but the command fails while it writes the coverage report, delete `coverage/`.
- **Git history**: CI uses a shallow clone without tags. Create a temporary repository in the test, and set `user.name`, `user.email` and `commit.gpgsign=false` there.
- **`assert_linear_performance`** can pass on quadratic code when the inputs are small. Confirm that it fails without the fix.
- **A child that exits 0 can still fail `assert_separately`**, because output on stderr counts as a failure. Read the stderr text. It often comes from a gem in your own `GEM_HOME`.

## Code

- **`autoload`**: when a file registered with `autoload` is also required directly, run that path with `ruby -w` and look for a circular require warning.
- **A new error path in a command**: `alert_error` alone leaves the exit status at 0. Check the status in the test.
