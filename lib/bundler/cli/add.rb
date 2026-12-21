# frozen_string_literal: true

module Bundler
  class CLI::Add
    attr_reader :gems, :options, :version

    def initialize(options, gems)
      @gems = gems
      @options = options
      @options[:group] = options[:group].split(",").map(&:strip) unless options[:group].nil?
      @version = options[:version].split(",").map(&:strip) unless options[:version].nil?
    end

    def run
      Bundler.ui.level = "warn" if options[:quiet]

      Bundler::CLI::Common.configure_cooldown(options)

      validate_options!
      gemfile = Bundler.default_gemfile
      lockfile = Bundler.default_lockfile
      original_gemfile = gemfile.read
      original_lockfile = lockfile.read if lockfile.file?

      inject_dependencies
      return if options["skip-install"]

      begin
        perform_bundle_install
        installed = true
      rescue Gem::Package::FormatError => e
        # Report a corrupt .gem as a normal Bundler error instead of the crash report.
        raise InstallError, "The gem could not be installed because it is corrupt: #{e.message}"
      ensure
        unless installed
          gemfile.write(original_gemfile)
          original_lockfile ? lockfile.write(original_lockfile) : FileUtils.rm_f(lockfile)
        end
      end
    end

    private

    def perform_bundle_install
      Installer.install(Bundler.root, Bundler.definition)
      Bundler.load.cache if Bundler.app_cache.exist?
    end

    def inject_dependencies
      dependencies = gems.map {|g| Bundler::Dependency.new(g, version, options) }

      Injector.inject(dependencies,
        conservative_versioning: options[:version].nil?, # Perform conservative versioning only when version is not specified
        pessimistic: options[:pessimistic],
        strict: options[:strict])
    end

    def validate_options!
      raise InvalidOption, "You cannot specify `--git` and `--github` at the same time." if options["git"] && options["github"]

      unless options["git"] || options["github"]
        raise InvalidOption, "You cannot specify `--branch` unless `--git` or `--github` is specified." if options["branch"]

        raise InvalidOption, "You cannot specify `--ref` unless `--git` or `--github` is specified." if options["ref"]
      end

      raise InvalidOption, "You cannot specify `--branch` and `--ref` at the same time." if options["branch"] && options["ref"]

      raise InvalidOption, "You cannot specify `--strict` and `--pessimistic` at the same time." if options[:strict] && options[:pessimistic]

      # raise error when no gems are specified
      raise InvalidOption, "Please specify gems to add." if gems.empty?

      version.to_a.each do |v|
        raise InvalidOption, "Invalid gem requirement pattern '#{v}'" unless Gem::Requirement::PATTERN.match?(v.to_s)
      end
    end
  end
end
