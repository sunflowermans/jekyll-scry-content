# frozen_string_literal: true

module Jekyll
  module ScryContent
    module Discovery
      module_function

      @explicit = []

      def register_explicit(gem_name:, manifest: "content/manifest.yml")
        @explicit << { gem_name: gem_name.to_s, manifest: manifest.to_s }
      end

      def explicit_registrations
        @explicit.dup
      end

      def reset_explicit!
        @explicit = []
      end

      def discover(site)
        config = site.config["scry_content"] || {}
        return [] if config["enabled"] == false

        manifests = []
        seen_gems = {}

        explicit_registrations.each do |entry|
          spec = Gem.loaded_specs[entry[:gem_name]]
          next unless spec

          manifests << Manifest.load(
            gem_name: entry[:gem_name],
            gem_path: spec.full_gem_path,
            manifest_rel: entry[:manifest]
          )
          seen_gems[entry[:gem_name]] = true
        end

        Gem.loaded_specs.each_value do |spec|
          next if seen_gems[spec.name]
          next unless spec.metadata["scry_content"].to_s == "true"

          manifest_rel = spec.metadata["scry_content_manifest"].to_s
          manifest_rel = "content/manifest.yml" if manifest_rel.empty?

          manifests << Manifest.load(
            gem_name: spec.name,
            gem_path: spec.full_gem_path,
            manifest_rel: manifest_rel
          )
        end

        filtered = filter_manifests(manifests, config)
        filtered.each(&:validate_schema!)
        filtered
      end

      def filter_manifests(manifests, config)
        only = Array(config["only"]).map(&:to_s).reject(&:empty?)
        exclude = Array(config["exclude"]).map(&:to_s).reject(&:empty?)

        filtered = manifests.select do |manifest|
          next false if exclude.include?(manifest.id) || exclude.include?(manifest.gem_name)
          next true if only.empty?

          only.include?(manifest.id) || only.include?(manifest.gem_name)
        end

        dedupe_variants(filtered)
      end

      # Prefer full-art over placeholders when the same adventure id appears twice.
      def dedupe_variants(manifests)
        by_id = manifests.group_by(&:id)
        chosen = []

        by_id.each_value do |group|
          if group.length == 1
            chosen << group.first
            next
          end

          winner = group.max_by(&:variant_priority)
          losers = group.reject { |m| m.equal?(winner) }
          Jekyll.logger.warn(
            "ScryContent:",
            "multiple gems for id=#{winner.id} (#{group.map(&:gem_name).join(', ')}); " \
            "using #{winner.gem_name} (variant=#{winner.variant.inspect})"
          )
          losers.each do |loser|
            Jekyll.logger.warn("ScryContent:", "skipping #{loser.gem_name}")
          end
          chosen << winner
        end

        chosen
      end

      def warn_missing_requirements!(manifests, config)
        warn_missing_rulesets!(manifests, config)
        warn_missing_content!(manifests, config)
      end

      def warn_missing_rulesets!(manifests, config)
        error = config["missing_ruleset"].to_s == "error"
        return unless error || warn_missing_ruleset?(config)

        provided = manifests.flat_map(&:provides).uniq
        manifests.each do |manifest|
          missing = manifest.requires_rulesets - provided
          next if missing.empty?

          message = "#{manifest.gem_name} requires ruleset(s) #{missing.join(', ')} but none are loaded"
          raise Jekyll::Errors::FatalException, "ScryContent: #{message}" if error

          Jekyll.logger.warn("ScryContent:", message)
        end
      end

      def warn_missing_content!(manifests, config)
        return unless warn_flag?(config, "warn_missing_content")

        loaded = manifests.flat_map { |manifest| [manifest.id, manifest.gem_name] + manifest.provides }.uniq
        manifests.each do |manifest|
          missing = manifest.requires_content.reject { |id| loaded.include?(id) }
          next if missing.empty?

          Jekyll.logger.warn(
            "ScryContent:",
            "#{manifest.gem_name} requires content gem(s) #{missing.join(', ')} but none are loaded"
          )
        end
      end

      # Defaults to true. `missing_ruleset: ignore` still disables when the new key is omitted.
      def warn_missing_ruleset?(config)
        return warn_flag?(config, "warn_missing_ruleset") if config.key?("warn_missing_ruleset")

        config["missing_ruleset"].to_s != "ignore"
      end

      def warn_flag?(config, key)
        return true unless config.key?(key)

        value = config[key]
        return false if value == false || value.nil?

        !%w[false off ignore].include?(value.to_s.downcase)
      end
    end
  end
end
