# jekyll-scry-content

Jekyll plugin that discovers **Scry content gems** (`scry-*`) and stages their `content/` files into the site source as symlinks so pages, images, and map YAML resolve at the usual paths.

## Install

```ruby
group :jekyll_plugins do
  gem "jekyll-scry-content", path: "../jekyll-scry-content"
end

gem "scry-seers-sanctum", path: "../scry-seers-sanctum"
```

```yaml
# _config.yml
plugins:
  - jekyll-scry-content

scry_content:
  enabled: true
  only: []
  exclude: []
  missing_ruleset: warn   # warn | error | ignore
```

## Content gem shape

```
scry-example/
├── content/
│   ├── manifest.yml
│   ├── docs/…
│   └── assets/…
└── *.gemspec   # metadata["scry_content"] = "true"
```

Site-owned files always win over gem symlinks. Staged paths are listed in `.gitignore` between `# BEGIN jekyll-scry-content` markers.

## Why symlinks?

Plugins such as `jekyll-image-links` read map YAML from `site.source` at build time. Staging keeps those paths identical to in-repo adventures without vendoring files in the site repository.
