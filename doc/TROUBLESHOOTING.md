# Troubleshooting common issues

Start with the guides:

- [Troubleshooting](https://guides.rubygems.org/troubleshooting/) covers native extension builds, dependency conflicts and `bundle doctor`.
- [TLS/SSL troubleshooting](https://guides.rubygems.org/rubygems_tls_ssl_troubleshooting_guide/) covers certificate and connection errors.
- [Bundler compatibility](https://guides.rubygems.org/bundler-compatibility/) lists the Ruby and RubyGems versions that each Bundler supports.

## Permission errors

`Gem::FilePermissionError` means that your Ruby is installed where you cannot write, which is common for the Ruby that comes with the operating system. Do not use `sudo`. Install Ruby with a version manager such as [rbenv](https://github.com/rbenv/rbenv) or [chruby](https://github.com/postmodern/chruby), or install the gem into your home directory:

    gem install <gem> --user-install

`gem env` shows that directory as `USER INSTALLATION DIRECTORY`. Add its `bin` directory to your `PATH`.

## Before you open an issue

Run the commands for the tool that fails:

| Problem with | Commands |
| --- | --- |
| Bundler | `bundle doctor` and `bundle env` |
| RubyGems | `gem env` |

Then [open an issue](https://github.com/ruby/rubygems/issues/new/choose) with the output and the steps to reproduce the problem. Remove credentials and private host names from the output first.
