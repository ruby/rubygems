# frozen_string_literal: true

module Bundler
  #
  # This class handles installing and switching to the version of bundler needed
  # by an application.
  #
  class SelfManager
    def restart_with_locked_bundler_if_needed(from_cache: false)
      restart_version = find_restart_version
      return unless restart_version

      if installed?(restart_version)
        restart_with(restart_version)
      elsif from_cache && (spec = cached_spec(restart_version))
        announce_install(restart_version)
        install_and_restart_with(restart_version, spec)
      end
    end

    def install_locked_bundler_and_restart_with_it_if_needed
      restart_version = find_restart_version
      return unless restart_version

      announce_install(restart_version)
      install_and_restart_with(restart_version, cached_spec(restart_version))
    end

    def update_bundler_and_restart_with_it_if_needed(target, pre: false)
      spec = resolve_update_version_from(target, pre: pre)
      return unless spec

      version = spec.version

      Bundler.ui.info "Updating bundler to #{version}."

      install(spec) unless installed?(version)

      restart_with(version)
    end

    # Reads the file directly, because walking the index can take many minutes
    # when the network drops the requests.
    def fetch_gem(version)
      remote = Source::Rubygems::Remote.new(Gem::URI("https://rubygems.org/"))
      Fetcher.new(remote).fetch_gem("bundler-#{version}.gem")
    end

    def cached_gem_path(version, cache_path = Bundler.app_cache)
      SharedHelpers.glob_files_in_dir("bundler-*.gem", cache_path.to_s).find do |path|
        file_version = File.basename(path, ".gem").delete_prefix("bundler-")
        Gem::Version.correct?(file_version) && Gem::Version.new(file_version) == version
      end
    end

    # Reads the spec of a bundler .gem file, checking the file against the
    # lockfile like any other gem.
    def verified_spec(path, version)
      spec = Bundler.rubygems.spec_from_gem(path)
      unless spec.name == "bundler" && spec.version == version && spec.platform == Gem::Platform::RUBY
        raise InstallError, "#{path} contains #{spec.full_name} instead of bundler-#{version}"
      end
      return spec unless Bundler.default_lockfile.file?

      locked = LockfileParser.new(Bundler.read_file(Bundler.default_lockfile))
      # 4.1.0 and 4.1.0.0 are equal, so look the checksum up as the lockfile spells it.
      version = locked.bundler_version if locked.bundler_version == version
      name_tuple = Gem::NameTuple.new("bundler", version, Gem::Platform::RUBY)
      locked.metadata_source.checksum_store.register(name_tuple, Checksum.from_gem_package(Gem::Package.new(path)))
      spec
    end

    private

    def announce_install(restart_version)
      if restart_version == lockfile_version
        Bundler.ui.info \
          "Bundler #{current_version} is running, but your lockfile was generated with #{lockfile_version}. " \
          "Installing Bundler #{lockfile_version} and restarting using that version."
      else
        Bundler.ui.info \
          "Bundler #{current_version} is running, but your configuration was #{restart_version}. " \
          "Installing Bundler #{restart_version} and restarting using that version."
      end
    end

    def install_and_restart_with(version, spec = nil)
      spec ||= find_latest_matching_spec(Gem::Requirement.new(version))

      if spec.nil?
        Bundler.ui.warn "Your lockfile is locked to a version of bundler (#{lockfile_version}) that doesn't exist at https://rubygems.org/. Going on using #{current_version}"
        return
      end

      install(spec)
    rescue StandardError => e
      Bundler.ui.trace e
      Bundler.ui.warn "There was an error installing the locked bundler version (#{lockfile_version}), rerun with the `--verbose` flag for more details. Going on using bundler #{current_version}."
    else
      restart_with(version)
    end

    def install(spec)
      spec.source.download(spec)
      spec.source.install(spec)
    end

    def restart_with(version)
      configured_gem_home = ENV["GEM_HOME"]
      configured_orig_gem_home = ENV["BUNDLER_ORIG_GEM_HOME"]
      configured_gem_path = ENV["GEM_PATH"]
      configured_orig_gem_path = ENV["BUNDLER_ORIG_GEM_PATH"]

      argv0 = File.exist?($PROGRAM_NAME) ? $PROGRAM_NAME : Process.argv0
      cmd = [argv0, *ARGV]
      unless File.executable?(argv0)
        # Gem.ruby is quoted if it contains whitespace, so split it into argv
        # elements to keep the quotes out of the exec'd command.
        require "shellwords"
        cmd.unshift(*Shellwords.split(Gem.ruby))
      end

      Bundler.with_original_env do
        Kernel.exec(
          {
            "GEM_HOME" => configured_gem_home,
            "BUNDLER_ORIG_GEM_HOME" => configured_orig_gem_home,
            "GEM_PATH" => configured_gem_path,
            "BUNDLER_ORIG_GEM_PATH" => configured_orig_gem_path,
            "BUNDLER_VERSION" => version.to_s,
          },
          *cmd
        )
      end
    end

    def needs_switching?(restart_version)
      autoswitching_applies? &&
        released?(restart_version) &&
        !running?(restart_version)
    end

    def autoswitching_applies?
      (ENV["BUNDLER_VERSION"].nil? || ENV["BUNDLER_VERSION"].empty?) &&
        ruby_can_restart_with_same_arguments? &&
        lockfile_version
    end

    def resolve_update_version_from(target, pre: false)
      requirement = Gem::Requirement.new(target)
      update_candidate = find_latest_matching_spec(requirement, pre: pre)

      if update_candidate.nil?
        raise InvalidOption, "The `bundle update --bundler` target version (#{target}) does not exist"
      end

      resolved_version = update_candidate.version
      needs_update = requirement.specific? ? !running?(resolved_version) : running_older_than?(resolved_version)

      return unless needs_update

      update_candidate
    end

    def local_specs
      @local_specs ||= Bundler::Source::Rubygems.new("allow_local" => true).specs.select {|spec| spec.name == "bundler" }
    end

    # `bundle cache` stores the locked bundler in vendor/cache, so that an
    # offline machine can switch to it. Read only that file, not every gem
    # there.
    def cached_spec(version)
      return unless path = cached_gem_path(version)

      spec = verified_spec(path, version)
      return unless spec.matches_current_metadata?

      source = Bundler::Source::Rubygems.new("allow_local" => true)
      source.cached!
      # The source looks for the file again, and could find another one.
      source.checksum_store.register(spec, Checksum.from_gem_package(Gem::Package.new(path)))
      spec.source = source
      spec
    end

    def remote_specs
      @remote_specs ||= begin
        source = Bundler::Source::Rubygems.new("remotes" => "https://rubygems.org")
        source.remote!
        source.add_dependency_names("bundler")
        source.specs.select(&:matches_current_metadata?)
      end
    end

    def find_latest_matching_spec(requirement, pre: false)
      Bundler.configure
      # A bare `bundle update --bundler` must stay on releases, like `gem update
      # --system`, so only `--pre` or a prerelease requirement opts into one.
      allow_prerelease = pre || requirement.prerelease?

      local_result = find_latest_matching_spec_from_collection(local_specs, requirement, allow_prerelease)
      return local_result if local_result && requirement.specific?

      remote_result = find_latest_matching_spec_from_collection(remote_specs, requirement, allow_prerelease)
      return remote_result if local_result.nil?

      [local_result, remote_result].compact.max
    end

    def find_latest_matching_spec_from_collection(specs, requirement, allow_prerelease)
      specs = specs.reject {|spec| spec.version.prerelease? } unless allow_prerelease

      specs.sort.reverse_each.find {|spec| requirement.satisfied_by?(spec.version) }
    end

    def running?(version)
      version == current_version
    end

    def running_older_than?(version)
      current_version < version
    end

    def released?(version)
      !version.to_s.end_with?(".dev")
    end

    def ruby_can_restart_with_same_arguments?
      $PROGRAM_NAME != "-e" && Process.argv0 != "-"
    end

    def installed?(restart_version)
      Bundler.configure

      Bundler.rubygems.find_bundler(restart_version.to_s)
    end

    def current_version
      @current_version ||= Bundler.gem_version
    end

    def lockfile_version
      return @lockfile_version if defined?(@lockfile_version)

      parsed_version = Bundler::LockfileParser.bundled_with
      @lockfile_version = parsed_version ? Gem::Version.new(parsed_version) : nil
    rescue ArgumentError
      @lockfile_version = nil
    end

    def find_restart_version
      return unless SharedHelpers.in_bundle?

      configured_version = Bundler.settings[:version]
      return if configured_version == "system"

      restart_version = configured_version == "lockfile" ? lockfile_version : Gem::Version.new(configured_version)
      return unless needs_switching?(restart_version)

      restart_version
    end
  end
end
