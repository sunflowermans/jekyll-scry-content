# frozen_string_literal: true

require "jekyll"

require_relative "scry_content/version"
require_relative "scry_content/manifest"
require_relative "scry_content/discovery"
require_relative "scry_content/config"
require_relative "scry_content/stager"
require_relative "scry_content/hooks"

module Jekyll
  module ScryContent
    class << self
      def register(gem_name:, manifest: "content/manifest.yml")
        Discovery.register_explicit(gem_name: gem_name, manifest: manifest)
      end
    end
  end
end
