# frozen_string_literal: true

module Jekyll
  module ScryContent
    module Hooks
      module_function

      def apply!(site)
        config = site.config["scry_content"] || {}
        return if config["enabled"] == false

        manifests = Discovery.discover(site)
        Discovery.warn_missing_requirements!(manifests, config)
        Config.merge!(site, manifests)
        Stager.new(site, manifests).stage!
      end
    end
  end
end

# Stage on every build/reset so pages, assets, and map YAML are visible to
# the reader and to plugins like jekyll-image-links (including `jekyll serve`).
Jekyll::Hooks.register :site, :after_reset do |site|
  Jekyll::ScryContent::Hooks.apply!(site)
end
