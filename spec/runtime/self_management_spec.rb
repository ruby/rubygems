# frozen_string_literal: true

Bundler::TestCase.describe "Self management" do
  describe "auto switching" do
    let(:previous_minor) do
      "9.3.0"
    end

    let(:current_version) do
      "9.4.0"
    end

    before do
      build_repo4 do
        build_bundler previous_minor

        build_bundler current_version

        build_gem "myrack", "1.0.0"
      end

      gemfile <<-G
        source "https://gem.repo4"

        gem "myrack"
      G

      pristine_system_gems "bundler-#{current_version}"
    end

    it "runs a program read from standard input when the locked Bundler is vendored" do
      lockfile_bundled_with(previous_minor)
      bundle_config "path vendor/bundle"
      bundle "install"

      sys_exec(Gem.ruby, dir: bundled_app) do |stdin|
        stdin.puts "require 'bundler/setup'; puts 'finished'"
      end
      expect(out).to eq("finished")
    end

    it "installs locked version when using system path and uses it" do
      lockfile_bundled_with(previous_minor)

      bundle_config "path.system true"
      bundle "install"
      expect(out).to include("Bundler #{current_version} is running, but your lockfile was generated with #{previous_minor}. Installing Bundler #{previous_minor} and restarting using that version.")

      # It uninstalls the older system bundler
      bundle "clean --force", artifice: nil
      expect(out).to eq("Removing bundler (#{current_version})")

      # App now uses locked version
      bundle "-v", artifice: nil
      expect(out).to eq(previous_minor)

      # App now uses locked version, even when not using the CLI directly
      file = bundled_app("bin/bundle_version.rb")
      create_file file, <<-RUBY
        #!#{Gem.ruby}
        require 'bundler/setup'
        puts '#{previous_minor}'
      RUBY
      file.chmod(0o777)
      cmd = Gem.win_platform? ? "#{Gem.ruby} bin/bundle_version.rb" : "bin/bundle_version.rb"
      in_bundled_app cmd
      expect(out).to eq(previous_minor)

      # Subsequent installs use the locked version without reinstalling
      bundle "install --verbose", artifice: nil
      expect(out).to include("Using bundler #{previous_minor}")
      expect(out).not_to include("Bundler #{current_version} is running, but your lockfile was generated with #{previous_minor}. Installing Bundler #{previous_minor} and restarting using that version.")
    end

    it "installs locked version when using local path and uses it" do
      lockfile_bundled_with(previous_minor)

      bundle_config "path vendor/bundle"
      bundle "install"
      expect(out).to include("Bundler #{current_version} is running, but your lockfile was generated with #{previous_minor}. Installing Bundler #{previous_minor} and restarting using that version.")
      expect(vendored_gems("gems/bundler-#{previous_minor}")).to exist

      # It does not uninstall the locked bundler
      bundle "clean"
      expect(out).to be_empty

      # App now uses locked version
      bundle "-v"
      expect(out).to eq(previous_minor)

      # Preserves original gem home when auto-switching
      bundle "exec ruby -e 'puts Bundler.original_env[\"GEM_HOME\"]'"
      expect(out).to eq(ENV["GEM_HOME"])

      # App now uses locked version, even when not using the CLI directly
      file = bundled_app("bin/bundle_version.rb")
      create_file file, <<-RUBY
        #!#{Gem.ruby}
        require 'bundler/setup'
        puts '#{previous_minor}'
      RUBY
      file.chmod(0o777)
      cmd = Gem.win_platform? ? "#{Gem.ruby} bin/bundle_version.rb" : "bin/bundle_version.rb"
      in_bundled_app cmd
      expect(out).to eq(previous_minor)

      # Subsequent installs use the locked version without reinstalling
      bundle "install --verbose"
      expect(out).to include("Using bundler #{previous_minor}")
      expect(out).not_to include("Bundler #{current_version} is running, but your lockfile was generated with #{previous_minor}. Installing Bundler #{previous_minor} and restarting using that version.")
    end

    it "installs locked version when using deployment option and uses it" do
      lockfile_bundled_with(previous_minor)

      bundle_config "deployment true"
      bundle "install"
      expect(out).to include("Bundler #{current_version} is running, but your lockfile was generated with #{previous_minor}. Installing Bundler #{previous_minor} and restarting using that version.")
      expect(vendored_gems("gems/bundler-#{previous_minor}")).to exist

      # It does not uninstall the locked bundler
      bundle "clean"
      expect(out).to be_empty

      # App now uses locked version
      bundle "-v"
      expect(out).to eq(previous_minor)

      # Subsequent installs use the locked version without reinstalling
      bundle "install --verbose"
      expect(out).to include("Using bundler #{previous_minor}")
      expect(out).not_to include("Bundler #{current_version} is running, but your lockfile was generated with #{previous_minor}. Installing Bundler #{previous_minor} and restarting using that version.")
    end

    it "does not try to install a development version" do
      lockfile_bundled_with("#{previous_minor}.dev")

      bundle "install --verbose"
      expect(out).not_to match(/restarting using that version/)

      bundle "-v"
      expect(out).to eq(current_version)
    end

    it "does not try to install when --local is passed" do
      lockfile_bundled_with(previous_minor)
      system_gems "myrack-1.0.0", path: local_gem_path

      bundle "install --local"
      expect(out).not_to match(/Installing Bundler/)

      bundle "-v"
      expect(out).to eq(current_version)
    end

    it "caches the locked version with bundle cache" do
      lockfile_bundled_with(previous_minor)

      bundle_config "path vendor/bundle"
      bundle "install"
      bundle "cache"
      expect(bundled_app("vendor/cache/bundler-#{previous_minor}.gem")).to exist
      expect(bundled_app("vendor/cache/bundler-#{current_version}.gem")).not_to exist
    end

    it "keeps the cached locked version when another bundler runs bundle cache" do
      lockfile_bundled_with(previous_minor)

      bundle_config "path vendor/bundle"
      bundle "install"
      bundle "cache"
      bundle "cache", env: { "BUNDLER_VERSION" => current_version }
      expect(bundled_app("vendor/cache/bundler-#{previous_minor}.gem")).to exist
    end

    it "fetches the locked version with bundle cache when it has no .gem file, like a default gem" do
      FileUtils.rm_f system_gem_path("cache/bundler-#{current_version}.gem")
      lockfile_bundled_with(current_version)

      bundle "cache"
      expect(out).to include("Fetching bundler #{current_version}")
      expect(bundled_app("vendor/cache/bundler-#{current_version}.gem")).to exist
    end

    it "warns and goes on with bundle cache when the locked version can't be fetched" do
      missing_minor = "#{current_version[0]}.999.999"
      lockfile_bundled_with(missing_minor)

      bundle "cache"
      expect(err).to include("bundler-#{missing_minor} can't be cached: ")
      expect(bundled_app("vendor/cache/myrack-1.0.0.gem")).to exist
    end

    it "installs the locked version from vendor/cache when --local is passed" do
      lockfile_bundled_with(previous_minor)

      bundle_config "path vendor/bundle"
      bundle "install"
      bundle "cache"
      FileUtils.rm_r(bundled_app("vendor/bundle"))

      bundle "install --local", artifice: "fail"
      expect(out).to include("Bundler #{current_version} is running, but your lockfile was generated with #{previous_minor}. Installing Bundler #{previous_minor} and restarting using that version.")
      expect(vendored_gems("gems/bundler-#{previous_minor}")).to exist

      bundle "-v", artifice: nil
      expect(out).to eq(previous_minor)
    end

    it "prefers the locked version in vendor/cache when installing without --local" do
      lockfile_bundled_with(previous_minor)

      bundle_config "path vendor/bundle"
      bundle "install"
      bundle "cache"
      FileUtils.rm_r(bundled_app("vendor/bundle"))

      bundle "install"
      expect(out).to include("Installing Bundler #{previous_minor} and restarting using that version.")
      expect(out).not_to include("Fetching bundler")
      expect(vendored_gems("gems/bundler-#{previous_minor}")).to exist
    end

    it "ignores a locked version in vendor/cache that does not support the running Ruby" do
      build_repo4 do
        build_bundler(previous_minor) {|s| s.required_ruby_version = "> #{Gem.ruby_version}" }
        build_bundler current_version
        build_gem "myrack", "1.0.0"
      end

      lockfile_bundled_with(previous_minor)
      FileUtils.mkdir_p bundled_app("vendor/cache")
      FileUtils.cp [gem_repo4("gems/bundler-#{previous_minor}.gem"), gem_repo4("gems/myrack-1.0.0.gem")], bundled_app("vendor/cache")

      bundle "install --local"
      expect(out).not_to include("Installing Bundler")
      expect(out).to include("Bundle complete!")

      bundle "-v"
      expect(out).to eq(current_version)
    end

    it "caches the version selected by the version setting" do
      lockfile_bundled_with(current_version)

      bundle_config "path vendor/bundle"
      bundle_config "version #{previous_minor}"
      bundle "install"
      bundle "cache"
      expect(bundled_app("vendor/cache/bundler-#{previous_minor}.gem")).to exist
      expect(bundled_app("vendor/cache/bundler-#{current_version}.gem")).not_to exist
    end

    it "caches the running bundler when it lives outside of the configured path" do
      lockfile_bundled_with(current_version)

      bundle_config "path vendor/bundle"
      bundle "cache"
      expect(out).not_to include("Fetching bundler")
      expect(bundled_app("vendor/cache/bundler-#{current_version}.gem")).to exist
    end

    it "does not fetch the locked version when bundle install or bundle update refreshes vendor/cache" do
      FileUtils.rm_f system_gem_path("cache/bundler-#{current_version}.gem")
      lockfile_bundled_with(current_version)
      FileUtils.mkdir_p bundled_app("vendor/cache")

      bundle "install"
      expect(out).not_to include("Fetching bundler")
      bundle "update --all"
      expect(out).not_to include("Fetching bundler")
      expect(bundled_app("vendor/cache/myrack-1.0.0.gem")).to exist
      expect(bundled_app("vendor/cache/bundler-#{current_version}.gem")).not_to exist
    end

    it "does not install a locked version in vendor/cache that does not match the lockfile checksum" do
      lockfile_bundled_with(previous_minor)

      bundle_config "path vendor/bundle"
      bundle "install"
      bundle "cache"
      FileUtils.rm_r(bundled_app("vendor/bundle"))

      lockfile <<~L
        GEM
          remote: https://gem.repo4/
          specs:
            myrack (1.0.0)

        PLATFORMS
          ruby

        DEPENDENCIES
          myrack

        CHECKSUMS
          bundler (#{previous_minor}) sha256=#{"0" * 64}

        BUNDLED WITH
          #{previous_minor}
      L

      ["install --local", "install"].each do |command|
        bundle command, raise_on_error: false
        expect(exitstatus).to eq(37)
        expect(err).to include("Bundler found mismatched checksums.")
        expect(vendored_gems("gems/bundler-#{previous_minor}")).not_to exist
      end
    end

    it "does not skip the lockfile checksum when the version in vendor/cache is spelled differently" do
      build_repo4 do
        build_bundler "#{previous_minor}.0"
        build_bundler current_version
        build_gem "myrack", "1.0.0"
      end

      lockfile <<~L
        GEM
          remote: https://gem.repo4/
          specs:
            myrack (1.0.0)

        PLATFORMS
          ruby

        DEPENDENCIES
          myrack

        CHECKSUMS
          bundler (#{previous_minor}) sha256=#{"0" * 64}

        BUNDLED WITH
          #{previous_minor}
      L
      FileUtils.mkdir_p bundled_app("vendor/cache")
      FileUtils.cp [gem_repo4("gems/bundler-#{previous_minor}.0.gem"), gem_repo4("gems/myrack-1.0.0.gem")], bundled_app("vendor/cache")

      bundle "install --local", raise_on_error: false
      expect(exitstatus).to eq(37)
      expect(err).to include("Bundler found mismatched checksums.")
    end

    it "warns and goes on with bundle cache when the downloaded file isn't a gem" do
      File.write(gem_repo4("gems/bundler-#{current_version}.gem"), "<html></html>")
      FileUtils.rm_f system_gem_path("cache/bundler-#{current_version}.gem")
      lockfile_bundled_with(current_version)

      bundle "cache"
      expect(err).to include("bundler-#{current_version} can't be cached: ")
      expect(Dir.children(bundled_app("vendor/cache"))).to eq(["myrack-1.0.0.gem"])
    end

    it "keeps the cached locked version when another version is configured" do
      lockfile_bundled_with(previous_minor)

      bundle_config "path vendor/bundle"
      bundle "install"
      bundle "cache"
      bundle "install", env: { "BUNDLE_VERSION" => "system" }
      expect(bundled_app("vendor/cache/bundler-#{previous_minor}.gem")).to exist
    end

    it "points to bundle cache when the new locked version replaces a cached one without a .gem file" do
      lockfile_bundled_with(current_version)
      FileUtils.rm_f system_gem_path("cache/bundler-#{current_version}.gem")
      FileUtils.mkdir_p bundled_app("vendor/cache")
      FileUtils.cp gem_repo4("gems/bundler-#{previous_minor}.gem"), bundled_app("vendor/cache")

      bundle "install"
      expect(err).to include("bundler-#{current_version} isn't cached because it has no .gem file here. Run `bundle cache` to download it.")
    end

    it "warns and goes on when the locked version can't be written to vendor/cache", :permissions do
      lockfile_bundled_with(current_version)

      bundle "cache"
      FileUtils.rm bundled_app("vendor/cache/bundler-#{current_version}.gem")
      FileUtils.chmod(0o555, bundled_app("vendor/cache"))

      begin
        bundle "install"
        expect(err).to include("bundler-#{current_version} can't be cached: ")
        expect(out).to include("Bundle complete!")
      ensure
        FileUtils.chmod(0o755, bundled_app("vendor/cache"))
      end
    end

    it "does not install the locked version from vendor/cache outside bundle install --local" do
      lockfile_bundled_with(previous_minor)

      bundle_config "path vendor/bundle"
      bundle "install"
      bundle "cache"
      FileUtils.rm_r(bundled_app("vendor/bundle"))

      bundle "-v", artifice: nil
      expect(out).to eq(current_version)
      expect(vendored_gems("gems/bundler-#{previous_minor}")).not_to exist
    end

    it "shows a discrete message if locked bundler does not exist" do
      missing_minor = "#{current_version[0]}.999.999"

      lockfile_bundled_with(missing_minor)

      bundle "install"
      expect(err).to eq("Your lockfile is locked to a version of bundler (#{missing_minor}) that doesn't exist at https://rubygems.org/. Going on using #{current_version}")

      bundle "-v"
      expect(out).to eq(current_version)
    end

    it "installs BUNDLE_VERSION version when using bundle config version x.y.z" do
      lockfile_bundled_with(current_version)

      bundle_config "version #{previous_minor}"
      bundle "install"
      expect(out).to include("Bundler #{current_version} is running, but your configuration was #{previous_minor}. Installing Bundler #{previous_minor} and restarting using that version.")

      bundle "-v"
      expect(out).to eq(previous_minor)
    end

    # Can only run when Gem::BundlerVersionFinder.bundler_versions reads
    # bundler configs
    it "requires the right bundler version from the config and run bundle CLI without re-exec", rubygems: ">= 4.1.0.a" do
      lockfile_bundled_with(current_version)

      bundle_config "version #{previous_minor}"
      bundle_config "path.system true"
      bundle "install"

      script = bundled_app("script.rb")
      create_file(script, "p 'executed once'")

      bundle "-v", env: { "RUBYOPT" => "-r#{script}" }
      expect(out).to eq(%("executed once"\n9.3.0))
    end

    it "does not try to install when using bundle config version global" do
      lockfile_bundled_with(previous_minor)

      bundle_config "version system"
      bundle "install"
      expect(out).not_to match(/restarting using that version/)

      bundle "-v"
      expect(out).to eq(current_version)
    end

    it "does not try to install when using bundle config version <dev-version>" do
      lockfile_bundled_with(previous_minor)

      bundle_config "version #{previous_minor}.dev"
      bundle "install"
      expect(out).not_to match(/restarting using that version/)

      bundle "-v"
      expect(out).to eq(current_version)
    end

    it "ignores malformed lockfile version" do
      lockfile_bundled_with("2.3.")

      bundle "install --verbose"
      expect(out).to include("Using bundler #{current_version}")
    end

    it "uses the right original script when re-execing, if `$0` has been changed to something that's not a script", :ruby_repo do
      system_gems "bundler-9.9.9", path: local_gem_path

      test = bundled_app("test.rb")

      create_file test, <<~RUBY
        $0 = "this is the program name"
        require "bundler/setup"
      RUBY

      lockfile_bundled_with("9.9.9")

      in_bundled_app "#{Gem.ruby} #{test}", raise_on_error: false
      expect(err).to include("Could not find myrack-1.0.0")
      expect(err).not_to include("this is the program name")
    end

    it "uses modified $0 when re-execing, if `$0` has been changed to a script", :ruby_repo do
      system_gems "bundler-9.9.9", path: local_gem_path

      runner = bundled_app("runner.rb")

      create_file runner, <<~RUBY
        $0 = ARGV.shift
        load $0
      RUBY

      script = bundled_app("script.rb")
      create_file script, <<~RUBY
        require "bundler/setup"
      RUBY

      lockfile_bundled_with("9.9.9")

      in_bundled_app "#{Gem.ruby} #{runner} #{script}", raise_on_error: false
      expect(err).to include("Could not find myrack-1.0.0")
    end

    private

    def lockfile_bundled_with(version)
      lockfile <<~L
        GEM
          remote: https://gem.repo4/
          specs:
            myrack (1.0.0)

        PLATFORMS
          #{lockfile_platforms}

        DEPENDENCIES
          myrack

        BUNDLED WITH
           #{version}
      L
    end
  end
end
