# frozen_string_literal: true

Bundler::TestCase.describe "bundler plugin uninstall" do
  before do
    build_repo2 do
      build_plugin "foo"
      build_plugin "kung-foo"
    end
  end

  it "shows proper error message when plugins are not specified" do
    bundle "plugin uninstall"
    expect(err).to include("No plugins to uninstall")
  end

  it "uninstalls specified plugins" do
    bundle "plugin install foo kung-foo --source https://gem.repo2"
    plugin_should_be_installed("foo")
    plugin_should_be_installed("kung-foo")

    bundle "plugin uninstall foo"
    expect(out).to include("Uninstalled plugin foo")
    plugin_should_not_be_installed("foo")
    plugin_should_be_installed("kung-foo")
  end

  it "shows proper message when plugin is not installed" do
    bundle "plugin uninstall foo"
    expect(err).to include("Plugin foo is not installed")
    plugin_should_not_be_installed("foo")
  end

  it "doesn't wipe out path plugins" do
    build_lib "path_plugin" do |s|
      s.write "plugins.rb"
    end
    path = lib_path("path_plugin-1.0")
    expect(path).to be_a_directory

    install_gemfile <<-G
      source 'https://gem.repo2'
      plugin 'path_plugin', :path => "#{path}"
      gem 'myrack', '1.0.0'
    G

    plugin_should_be_installed("path_plugin")
    expect(Bundler::Plugin.index.plugin_path("path_plugin")).to eq path

    bundle "plugin uninstall path_plugin"
    expect(out).to include("Uninstalled plugin path_plugin")
    plugin_should_not_be_installed("path_plugin")
    # the actual gem still exists though
    expect(path).to be_a_directory
  end

  describe "when the index has a path that leads out of the plugin root" do
    let(:plugin_root) { bundled_app(".bundle/plugin") }
    let(:outside) { tmp("outside") }

    before do
      gemfile ""
      FileUtils.mkdir_p plugin_root
      FileUtils.mkdir_p outside.join("precious")
    end

    def write_plugin_index(path)
      File.write plugin_root.join("index"), <<~YAML
        ---
        plugin_paths:
          foo: "#{path}"
      YAML
    end

    it "keeps a directory that the path reaches through parent references" do
      write_plugin_index "#{plugin_root}/../../../outside/precious"

      bundle "plugin uninstall foo"
      expect(out).to include("Uninstalled plugin foo")
      plugin_should_not_be_installed("foo")
      expect(outside.join("precious")).to be_a_directory
    end

    it "keeps a directory that the path reaches through a symlink", if: !Gem.win_platform? do
      File.symlink outside, plugin_root.join("link")
      write_plugin_index "link/precious"

      bundle "plugin uninstall foo"
      expect(out).to include("Uninstalled plugin foo")
      plugin_should_not_be_installed("foo")
      expect(outside.join("precious")).to be_a_directory
    end

    it "removes only the link when the plugin itself is a symlink", if: !Gem.win_platform? do
      File.symlink outside, plugin_root.join("link")
      write_plugin_index "link"

      bundle "plugin uninstall foo"
      expect(File.symlink?(plugin_root.join("link"))).to be false
      expect(outside.join("precious")).to be_a_directory
    end
  end

  it "removes the files of a plugin when the plugin root is reached through a symlink", if: !Gem.win_platform? do
    gemfile ""
    bundle "plugin install foo --source https://gem.repo2"
    FileUtils.mv bundled_app(".bundle"), tmp("app_config")
    File.symlink tmp("app_config"), bundled_app(".bundle")
    expect(local_plugin_gem("foo-1.0")).to be_a_directory

    bundle "plugin uninstall foo"
    plugin_should_not_be_installed("foo")
    expect(local_plugin_gem("foo-1.0")).not_to exist
  end

  describe "with --all" do
    it "uninstalls all installed plugins" do
      bundle "plugin install foo kung-foo --source https://gem.repo2"
      plugin_should_be_installed("foo")
      plugin_should_be_installed("kung-foo")

      bundle "plugin uninstall --all"
      plugin_should_not_be_installed("foo")
      plugin_should_not_be_installed("kung-foo")
    end

    it "shows proper no plugins installed message when no plugins installed" do
      bundle "plugin uninstall --all"
      expect(out).to include("No plugins installed")
    end
  end
end
