# frozen_string_literal: true

module Bundler
  # Explains why gems that a command was not asked to change ended up on an
  # older version, by comparing the locked specs from before and after it.
  class CLI::DowngradeNotes
    def initialize(previous_specs, current_specs, definition)
      @previous = previous_specs.group_by(&:name)
      @current = current_specs.group_by(&:name)
      @overrides = definition.overrides
      @gemfile_dependencies = definition.dependencies
      @downgraded = (@previous.keys & @current.keys).select {|name| unrequested_downgrade?(name) }.sort
    end

    def output
      return if @downgraded.empty?

      lines = @downgraded.flat_map {|name| explain(name) }
      newer = @downgraded.one? ? "a newer version that works" : "newer versions that work"
      lines << "Run `bundle update #{@downgraded.join(" ")}` to look for #{newer} with the rest of the bundle."
      Bundler.ui.warn lines.join("\n")
    end

    private

    # The Gemfile itself can rule the previous version out, with a requirement,
    # an override or another source. The version of a path or git gem is
    # whatever its source has.
    def unrequested_downgrade?(name)
      previous_version = version(@previous, name)
      return false unless version(@current, name) < previous_version
      return false unless (@previous[name] + @current[name]).all? {|spec| spec.source.is_a?(Source::Rubygems) }
      return false if @previous[name].any?(&:source_changed?)

      requested = @gemfile_dependencies.select {|dep| dep.name == name } << Gem::Dependency.new(name)
      requested.all? {|dep| apply_override_to(dep).requirement.satisfied_by?(previous_version) }
    end

    def explain(name)
      previous = full_name(@previous, name)
      lines = ["Note: #{name} was downgraded from #{version(@previous, name)} to #{version(@current, name)}."]

      # Gems released together all conflict with each other's older versions,
      # so only name the ones that were downgraded too when nothing else is left.
      conflicts = conflicts_for(name)
      root_conflicts = conflicts.except(*@downgraded)
      if root_conflicts.any?
        lines.concat(root_conflicts.values.map {|line| "  #{line}" })
      elsif conflicts.any?
        others = conflicts.keys.map {|other| full_name(@current, other) }
        lines << "  #{previous} does not work with #{to_sentence(others)}, which #{others.one? ? "was" : "were"} also downgraded."
      end

      removed = removed_dependencies(name)
      if removed.any?
        lines << "  #{to_sentence(removed)}, which #{previous} depends on, #{removed.one? ? "is" : "are"} no longer in the lockfile."
      end

      lines
    end

    # The gems in the new lockfile that the previous version of the given gem
    # can't be used with, each with the dependency that rules it out. That
    # dependency can belong to a gem that is gone from the new lockfile.
    def conflicts_for(name)
      conflicts = {}

      with_removed_dependencies(name).each do |owner|
        dependencies(@previous, owner).each do |dep|
          next if !@current.key?(dep.name) || dep.requirement.satisfied_by?(version(@current, dep.name))

          conflicts[dep.name] ||= "#{full_name(@previous, owner)} depends on #{SharedHelpers.pretty_dependency(dep)}, but #{full_name(@current, dep.name)} was selected."
        end
      end

      @current.each_key do |dependent|
        dep = dependencies(@current, dependent).find {|d| d.name == name && !d.requirement.satisfied_by?(version(@previous, name)) }
        next unless dep

        conflicts[dependent] ||= "#{full_name(@current, dependent)} depends on #{SharedHelpers.pretty_dependency(dep)}, which does not allow #{full_name(@previous, name)}."
      end

      conflicts
    end

    def with_removed_dependencies(name)
      names = [name]
      names.each {|owner| names.concat(removed_dependencies(owner) - names) }
    end

    def removed_dependencies(name)
      dependencies(@previous, name).map(&:name).uniq.select {|dep| @previous.key?(dep) && !@current.key?(dep) }
    end

    def dependencies(specs, name)
      specs[name].flat_map {|spec| Override.rewrite_dependencies(@overrides, name, spec.runtime_dependencies) }.uniq.map {|dep| apply_override_to(dep) }
    end

    def apply_override_to(dep)
      override = Override.find_for(@overrides, dep.name, :version)
      override ? Gem::Dependency.new(dep.name, override.apply_to(dep.requirement)) : dep
    end

    def version(specs, name)
      specs[name].map(&:version).max
    end

    def full_name(specs, name)
      "#{name} #{version(specs, name)}"
    end

    def to_sentence(words)
      [words[0...-1].join(", "), words[-1]].reject(&:empty?).join(" and ")
    end
  end
end
