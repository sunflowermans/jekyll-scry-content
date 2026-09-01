# frozen_string_literal: true

Gem::Specification.new do |spec|
  spec.name = "jekyll-scry-content"
  spec.version = File.read(File.expand_path("lib/jekyll/scry_content/version.rb", __dir__))
    .match(/VERSION\s*=\s*"([^"]+)"/)[1]
  spec.authors = ["directsun"]
  spec.email = []

  spec.summary = "Jekyll plugin that loads Scry content gems (pages, assets, and config) into a site."
  spec.description = "Discovers installed scry-* gems, stages their content into the site source, " \
                     "and merges optional config. Pair with adventure, ruleset, and style content gems."
  spec.homepage = "https://github.com/sunflowermans/jekyll-scry-content"
  spec.license = "MIT"

  spec.required_ruby_version = ">= 3.0"

  spec.metadata = {
    "homepage_uri" => spec.homepage,
    "source_code_uri" => spec.homepage,
    "allowed_push_host" => "https://rubygems.org"
  }

  spec.files = Dir.glob("lib/**/*") + %w[LICENSE README.md]
  spec.require_paths = ["lib"]

  spec.add_dependency "jekyll", ">= 3.8", "< 5.0"
end
