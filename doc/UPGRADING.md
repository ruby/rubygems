# How to upgrade/downgrade RubyGems and Bundler:

RubyGems and Bundler are released together. `gem update --system` also installs the matching version of Bundler.

## Upgrade Recipe

    $ gem update --system

To move a project to that version of Bundler, run this in the project:

    $ bundle update --bundler

## Downgrade Recipe

    $ gem update --system <version>
    $ bundle update --bundler=<version>

The two version numbers are the same from 4.0 on. RubyGems 3.x is paired with Bundler 2.x, so RubyGems 3.7.2 goes with Bundler 2.7.2.

RubyGems cannot be downgraded below the oldest version that supports your Ruby. The [available versions](https://rubygems.org/gems/rubygems-update/versions) are listed on RubyGems.org.

## Install a pre-release version

    $ gem update --system --pre
    $ bundle update --bundler=<version>

## Install from source

*   Download from: https://rubygems.org/pages/download
*   Unpack into a directory and `cd` there
*   Install with: `ruby setup.rb`
