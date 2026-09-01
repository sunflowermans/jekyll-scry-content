# frozen_string_literal: true

module Jekyll
  module ScryContent
    # Merges YAML from each gem's `config_file` into `site.config` in memory.
    # Files are never staged into the site source, so Jekyll does not read them
    # as `_config.yml`. Later gems overlay earlier gems; site `_config.yml` wins.
    module Config
      module_function

      def merge!(site, manifests)
        combined = {}
        sources = []

        manifests.each do |manifest|
          fragment = manifest.config
          next if fragment.empty?

          combined = deep_merge(combined, fragment)
          sources << manifest
        end

        return if combined.empty?

        combined.each do |key, value|
          site.config[key] = deep_merge(value, site.config[key])
        end

        Jekyll.logger.info(
          "ScryContent:",
          "merged config from #{sources.map(&:describe).join(', ')}"
        )
      end

      def deep_merge(base, overlay)
        return dup_value(base) if overlay.nil?
        return dup_value(overlay) unless hash?(base) && hash?(overlay)

        result = stringify_keys(base)
        stringify_keys(overlay).each do |key, value|
          result[key] = result.key?(key) ? deep_merge(result[key], value) : dup_value(value)
        end
        result
      end

      def hash?(value)
        value.is_a?(Hash)
      end

      def stringify_keys(hash)
        hash.each_with_object({}) do |(key, value), out|
          out[key.to_s] = value
        end
      end

      def dup_value(value)
        case value
        when Hash
          value.each_with_object({}) { |(key, child), out| out[key.to_s] = dup_value(child) }
        when Array
          value.map { |child| dup_value(child) }
        else
          value
        end
      end
    end
  end
end
