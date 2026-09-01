# frozen_string_literal: true

module Jekyll
  module ScryContent
    class Manifest
      SUPPORTED_SCHEMA_VERSIONS = [1].freeze
      VARIANT_PRIORITY = {
        "full-art" => 2,
        "placeholders" => 1
      }.freeze

      attr_reader :gem_name, :gem_path, :data, :path

      def self.load(gem_name:, gem_path:, manifest_rel:)
        require "yaml"

        path = File.join(gem_path, manifest_rel)
        raise ArgumentError, "scry content manifest missing for #{gem_name}: #{path}" unless File.file?(path)

        data = YAML.safe_load(File.read(path), permitted_classes: [Date, Time, Symbol], aliases: true)
        raise ArgumentError, "scry content manifest must be a mapping: #{path}" unless data.is_a?(Hash)

        new(gem_name: gem_name, gem_path: gem_path, path: path, data: data)
      end

      def initialize(gem_name:, gem_path:, path:, data:)
        @gem_name = gem_name
        @gem_path = gem_path
        @path = path
        @data = data
      end

      def id
        data["id"] || gem_name
      end

      def kind
        data["kind"] || "adventure"
      end

      def variant
        data["variant"].to_s
      end

      def variant_priority
        VARIANT_PRIORITY.fetch(variant, 0)
      end

      def title
        data["title"] || id
      end

      # Integer from the manifest, or nil if omitted.
      def schema_version
        raw = data["schema_version"]
        return nil if raw.nil? || (raw.respond_to?(:empty?) && raw.empty?)

        Integer(raw)
      rescue ArgumentError, TypeError
        raise ArgumentError,
              "#{gem_name}: schema_version must be an integer, got #{raw.inspect}"
      end

      # Gemspec / Bundler version (what a Gemfile pins).
      def gem_version
        spec = Gem.loaded_specs[gem_name]
        spec&.version&.to_s
      end

      # e.g. "scry-seers-sanctum 3.2.1"
      def describe
        label = gem_name.dup
        label << " #{gem_version}" if gem_version && !gem_version.empty?
        label
      end

      def validate_schema!
        version = schema_version
        if version.nil?
          Jekyll.logger.warn(
            "ScryContent:",
            "#{gem_name}: manifest has no schema_version; assuming #{SUPPORTED_SCHEMA_VERSIONS.max}"
          )
          return
        end

        return if SUPPORTED_SCHEMA_VERSIONS.include?(version)

        raise Jekyll::Errors::FatalException,
              "ScryContent: #{gem_name}: unsupported schema_version #{version} " \
              "(jekyll-scry-content #{Jekyll::ScryContent::VERSION} supports " \
              "#{SUPPORTED_SCHEMA_VERSIONS.join(', ')})"
      end

      def content_root
        File.join(gem_path, "content")
      end

      def include_globs
        globs = Array(data["include"]).map(&:to_s).reject(&:empty?)
        globs.empty? ? ["docs/**", "assets/**"] : globs
      end

      def requires_rulesets
        require_ids("rulesets")
      end

      def requires_content
        require_ids("content")
      end

      def provides
        list = Array(data["provides"]).map(&:to_s)
        list << id if kind == "ruleset" && !list.include?(id)
        list
      end

      def nav_order
        nav = data["nav"]
        return nil unless nav.is_a?(Hash)

        nav["order"]
      end

      # Path relative to content/, or nil. Inline mappings are not allowed.
      def config_file
        raw = data["config_file"]
        return nil if raw.nil? || (raw.respond_to?(:empty?) && raw.empty?)
        if raw.is_a?(Hash) || raw.is_a?(Array)
          raise ArgumentError,
                "#{gem_name}: config_file must be a filename (e.g. config.yml), not inline settings"
        end

        rel = raw.to_s.sub(%r{\A\./}, "")
        raise ArgumentError, "#{gem_name}: config_file is empty" if rel.empty?
        if rel.start_with?("/", "~") || rel.split("/").include?("..")
          raise ArgumentError, "#{gem_name}: config_file must be a path under content/"
        end
        if jekyll_config_basename?(File.basename(rel))
          raise ArgumentError,
                "#{gem_name}: config_file cannot be #{File.basename(rel)} " \
                "(Jekyll reads that name as site config)"
        end

        rel
      end

      def config
        rel = config_file
        return {} unless rel

        require "yaml"

        path = File.join(content_root, rel)
        unless File.file?(path)
          raise ArgumentError, "#{gem_name}: config_file #{rel.inspect} not found at #{path}"
        end

        loaded = YAML.safe_load(File.read(path), permitted_classes: [Date, Time, Symbol], aliases: true)
        unless loaded.is_a?(Hash)
          raise ArgumentError, "#{gem_name}: config_file #{rel.inspect} must be a YAML mapping"
        end

        loaded
      end

      def skip_stage?(rel)
        return true if rel == "manifest.yml"
        return true if config_file && rel == config_file
        return true if jekyll_config_basename?(File.basename(rel))

        false
      end

      def jekyll_config_basename?(name)
        %w[_config.yml _config.yaml _config.toml].include?(name.to_s.downcase)
      end

      private

      def require_ids(key)
        requires = data["requires"]
        return [] unless requires.is_a?(Hash)

        Array(requires[key]).map(&:to_s).reject(&:empty?)
      end
    end
  end
end
