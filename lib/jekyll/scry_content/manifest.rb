# frozen_string_literal: true

module Jekyll
  module ScryContent
    class Manifest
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

      def config
        raw = data["config"]
        raw.is_a?(Hash) ? raw : {}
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
