# frozen_string_literal: true

RSpec.describe "bundle add when the install step fails" do
  before do
    build_repo4 do
      build_gem "myrack", "1.0.0"
      build_gem "foo", "1.0.0"
    end

    install_gemfile <<-G
      source "https://gem.repo4"
      gem "myrack"
    G
  end

  it "restores Gemfile and Gemfile.lock when the gem download 404s" do
    gemfile = File.read(bundled_app_gemfile)
    lockfile = File.read(bundled_app_lock)
    FileUtils.rm(gem_repo4("gems/foo-1.0.0.gem"))

    bundle "add foo", raise_on_error: false

    expect(File.read(bundled_app_gemfile)).to eq(gemfile)
    expect(File.read(bundled_app_lock)).to eq(lockfile)
  end

  it "restores both files and reports a corrupt gem without a crash report" do
    gemfile = File.read(bundled_app_gemfile)
    lockfile = File.read(bundled_app_lock)
    File.binwrite(gem_repo4("gems/foo-1.0.0.gem"), "CORRUPT_NOT_A_TAR_ARCHIVE")

    bundle "add foo", raise_on_error: false

    expect(err).not_to include("ERROR REPORT TEMPLATE")
    expect(File.read(bundled_app_gemfile)).to eq(gemfile)
    expect(File.read(bundled_app_lock)).to eq(lockfile)
  end
end
