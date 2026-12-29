---
name: update-docs
description: Update the documentation that belongs to a code change in ruby/rubygems. Use when adding, changing or removing a Bundler command, option or setting, when editing a man page, and when a man page check fails in CI.
---

# Update documentation

`doc/DOCUMENTATION.md` has the procedure for man pages.

## Where to write

| Change | Place |
| --- | --- |
| Bundler command or option | `lib/bundler/man/bundle-<command>.1.ronn` |
| Bundler setting | `lib/bundler/man/bundle-config.1.ronn` |
| Gemfile syntax | `lib/bundler/man/gemfile.5.ronn` |
| `gem` command or option | The help text in `lib/rubygems/commands/<command>_command.rb` |
| Guide or tutorial | The [rubygems/guides](https://github.com/rubygems/guides) repository |
| Working on this repository | `doc/` |

Do not edit `CHANGELOG.md`. It is generated from pull request titles and labels.

## Man pages

1. Edit the `.ronn` file.
2. Run `bin/rake man:set_current_date man:build`, and commit the generated page together with the source.
3. Check that `git status` lists only the pages you meant to change.
4. Run `bin/test-unit spec/commands/help_spec.rb` and `bin/rake quality:check`.

- A new setting must be in the list of available keys in `bundle-config.1.ronn`, in alphabetical order. `quality:check` fails otherwise.
- `man:build` deletes the generated pages before it writes them. If it fails halfway, restore the missing pages with `git checkout` and try again.
- If it fails while loading `nokogiri`, run it with a released Ruby. A prerelease Ruby may have no precompiled `nokogiri`.
- `bin/rake man:check` reports any uncommitted change as out of sync. Commit first.
