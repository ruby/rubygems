# Getting Started

## Prerequisites and Setup

[Fork the ruby/rubygems repo](https://github.com/ruby/rubygems) and clone the fork onto your machine. ([Follow this tutorial](https://docs.github.com/en/pull-requests/how-tos/work-with-forks/fork-a-repo) for instructions on forking a repo.)

This repository does not have a root `Gemfile`. Development dependencies are managed through purpose-specific gem files in `tool/bundler/` (e.g., `test_gems.rb`, `rubocop_gems.rb`). Use the following rake task instead of `bundle install`:

    bin/rake setup

> **NOTE**: If the above fails with permission related errors, you're most
> likely using a global Ruby installation (like the one packaged by your OS),
> which sets `GEM_HOME` to a location regular users can't write to. Consider
> using a Ruby version manager like [RVM](https://github.com/rvm/rvm),
> [rbenv](https://github.com/rbenv/rbenv),
> [chruby](https://github.com/postmodern/chruby) or [asdf](https://github.com/asdf-vm/asdf-ruby). These will install Ruby to a
> location regular users can write to, so you won't run into permission issues.
> Alternatively, consider setting `GEM_HOME` environment variable to a writable
> location with something like `export GEM_HOME=/tmp/rubygems.gems` and try
> again.

## Testing Your Local Changes

### RubyGems Commands

To run RubyGems commands like `gem install` from your local copy:

    ruby -Ilib exe/gem install

### Bundler Commands

To run Bundler commands like `bundle install` from your local copy:

    bin/bundle install

## Running Tests

RubyGems and Bundler use [test-unit](https://github.com/test-unit/test-unit). `bin/test-unit` runs the test files of both, and each has its own rake tasks.

### RubyGems Tests (test-unit)

To run the entire RubyGems test suite:

    bin/rake test

To run an individual test file, for example `test/rubygems/test_deprecate.rb`:

    bin/test-unit test/rubygems/test_deprecate.rb

To run a specific test method named `test_default`:

    bin/test-unit test/rubygems/test_deprecate.rb -n /test_default/

### Bundler Tests (test-unit)

The specs in `spec/` start with `Bundler::TestCase.describe` and are written in the syntax of RSpec. `spec/support/example_group.rb` and `spec/support/expect.rb` provide the parts of it that the specs use. An example can also use the assertions of test-unit, such as `assert_equal`.

To run all Bundler specs (both regular and realworld):

    bin/rake spec:all

This runs `spec:regular` and `spec:realworld`. The full suite takes 20-30 minutes.

To run an individual spec file:

    bin/test-unit spec/install/gems/standalone_spec.rb

To run the example or the group at a line, or the examples with a matching name:

    bin/test-unit spec/install/gems/standalone_spec.rb:122
    bin/test-unit spec/install/gems/standalone_spec.rb -n /git/

More than one spec file or a directory runs in parallel, with a process for each file:

    bin/test-unit spec/install

`--n-workers=N` sets the number of processes, and `--no-parallel` runs all of them in one process.

For realworld higher level specs (also run in CI):

    bin/rake spec:realworld

## Developing Bundler and RubyGems Together

Bundler's test suite runs against the RubyGems version selected by the `RGV` environment variable. It defaults to `.`, the RubyGems in this repository, so no setup is needed for the usual case of developing Bundler and RubyGems together:

    bin/test-unit spec

To run the `bundle` commands of the specs on the RubyGems shipped with your Ruby, as the system-rubygems-bundler CI job does:

    RGV=system bin/test-unit spec

You can also name a RubyGems tag. It must be a version that your Ruby and Bundler support, and `required_rubygems_version` in `bundler.gemspec` is the oldest one:

    RGV=v4.0.0 bin/test-unit spec

## Code Style and Quality

Check code style and the repository's own rules:

    bin/rake lint

This runs the linters of CI one after another and lists the ones that failed at the end. It needs [uv](https://docs.astral.sh/uv/) for `codespell`, `yamllint` and `zizmor`. `bin/rake -T lint` lists the tasks for a single linter.

`bin/rake rubocop` installs the lint gems and checks every file. After that, `bin/rubocop <file>` checks a single file.

## Shell Aliases (Optional)

Set up a shell alias to run Bundler from your clone for convenience.

### Bash

Add this to your `~/.bashrc` or `~/.bash_profile`:

    alias dbundle='ruby /[repo root]/bin/bundle'

See [this tutorial](https://www.moncefbelyamani.com/create-aliases-in-bash-profile-to-assign-shortcuts-for-common-terminal-commands/) for adding aliases to your `~/.bashrc` profile.

### Windows (PowerShell)

Add this to your [PowerShell profile](https://learn.microsoft.com/en-us/powershell/module/microsoft.powershell.core/about/about_profiles?view=powershell-7.4) (use `vim $profile` on the command line if you have `vim` installed):

```powershell
function dbundle
{
	& "ruby.exe" E:\[repo root]\bin\bundle $args
}
```

For a better command line experience on Windows, consider using [Windows Terminal](https://github.com/microsoft/terminal).

## Git Commits

Please sign your commits. Although not required to contribute, it ensures that code you submit wasn't altered during transfer and proves it came from you.

See [Git commit signing documentation](https://git-scm.com/book/en/v2/Git-Tools-Signing-Your-Work) or [GitHub's guide](https://docs.github.com/en/authentication/managing-commit-signature-verification/signing-commits) for details on generating signatures and automatically signing your commits.

## Debugging

See [DEBUGGING.md](DEBUGGING.md) for debugging tips and techniques.
