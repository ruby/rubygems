# How to Contribute

Thank you for your interest in contributing to RubyGems and Bundler! Community involvement is essential to both RubyGems and Bundler. We welcome contributions from everyone, and we want to keep it as easy as possible to contribute changes.

## Code of Conduct

By participating in this project, you agree to abide by the terms of the [Code of Conduct](CODE_OF_CONDUCT.md).

## Your Responsibility as a Contributor

You are fully responsible for everything you submit, whether you wrote it yourself or used an AI tool. Understand your change, test it, and be ready to explain why it is correct. You are welcome to use AI to write or translate your replies, but we treat every reply as your own words.

Please open issues and pull requests for bugs you have run into or features you need. We do not accept pull requests whose only purpose is to fix an issue someone else reported. If the same problem affects you, describe how you hit it.

We may close contributions that do not meet these expectations without a detailed explanation.

## Getting Started

Before submitting a contribution:

1. **Set up your development environment** - See [GETTING_STARTED.md](doc/GETTING_STARTED.md) for detailed setup instructions
2. **Understand the repository structure** - This is a monorepo containing both RubyGems and Bundler:
   - RubyGems and Bundler share the root `lib/` and `exe/` directories, with Bundler code under `lib/bundler/`

## Contribution Guidelines

All contributions to this repository should follow these guidelines:

1. **Write tests** - New features must be coupled with tests. Bug fixes should include a test that reproduces the issue.

2. **Code style compliance**:
   - No trailing whitespace
   - Use two-space indentation
   - Run `bin/rake rubocop` to check style compliance

3. **File management** (RubyGems only):
   - If you add or remove files in the RubyGems portion of the repo, update `Manifest.txt` by running `bin/rake update_manifest`

4. **Preserve version history**:
   - Don't modify version numbers or changelog files directly; maintainers handle these

5. **Ask questions** - Have questions? Feel free to [open an issue](https://github.com/ruby/rubygems/issues)

For more information on contributing to the RubyGems ecosystem, see [guides.rubygems.org/contributing](https://guides.rubygems.org/contributing/).

## First-Time Contributors

Here are some great ways to begin:

- **Test prerelease versions**: Run `gem install bundler --pre` and report any issues
- **Report bugs or suggest features**: [Open an issue](https://github.com/ruby/rubygems/issues/new?labels=Bundler&template=bundler-related-issue.md) (see [new features documentation](doc/NEW_FEATURES.md))
- **Improve documentation**: Contribute to the [guides](https://guides.rubygems.org/) or [man pages](https://guides.rubygems.org/command-reference/bundle/)
- **Triage issues**: [Check issue completeness](doc/ISSUE_TRIAGE.md) and help close incomplete reports
- **Write tests**: Add failing tests for [reported bugs](https://github.com/ruby/rubygems/issues) or backfill missing test coverage
- **Review pull requests**: Provide feedback on [pull requests](https://github.com/ruby/rubygems/pulls)
- **Improve code**: No patch is too small—fix typos, improve code clarity, or clean up whitespace
- **Contribute features**: See [adding new features](doc/NEW_FEATURES.md)

## Pull Request Guidelines

See [doc/PULL_REQUESTS.md](doc/PULL_REQUESTS.md) for detailed guidelines.

## Community and Support

Community involvement is vital to both projects:

- **Answer questions**: Help others on the [issue tracker](https://github.com/ruby/rubygems/issues) or [Stack Overflow](https://stackoverflow.com/questions/tagged/bundler) (questions about RubyGems, Bundler, and Ruby in general are welcome)
- **Share knowledge**: Write blog posts, create examples, make videos, or share your experiences
- **Improve documentation**: Suggest improvements to [guides.rubygems.org](https://guides.rubygems.org/) via issues or pull requests on the [guides](https://github.com/rubygems/guides) repository

## Supporting the Projects

RubyGems is a community project. Please consider sponsoring [individual contributors for their great OSS
work](https://github.com/ruby/rubygems/graphs/contributors).

In addition, Ruby Central administers grant-funded work for improvements to `ruby/rubygems`, as well as running
RubyGems.org (the service). You can support Ruby Central by attending or [sponsoring](mailto:sponsors@rubycentral.org)
a [RubyConf](https://rubyconf.org/), or by [joining as a supporting member](https://rubycentral.org/#/portal/signup).
