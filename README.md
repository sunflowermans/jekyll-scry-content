# jekyll-scry-content

Jekyll plugin that discovers **Scry content gems** (`scry-*`), stages their `content/` files into the site source as symlinks, and merges optional `config:` fragments (for example Just the Docs callouts).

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

## Config fragments

A content gem can merge keys into the host site's config via `config:` in `manifest.yml`. Later gems overlay earlier gems; values in the site `_config.yml` win on conflicts.

```yaml
# content/manifest.yml
kind: style
config:
  callouts:
    monster:
      title: Monster
      color: red
```

This is how `scry-rpg-callouts` registers Just the Docs callouts without editing the host `_config.yml`.

## Why symlinks?

Plugins such as `jekyll-image-links` read map YAML from `site.source` at build time. Staging keeps those paths identical to in-repo adventures without vendoring files in the site repository.
