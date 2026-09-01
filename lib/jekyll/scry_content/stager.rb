# frozen_string_literal: true

require "fileutils"
require "pathname"

module Jekyll
  module ScryContent
    # Materializes content-gem files into the site source as symlinks so
    # Jekyll and plugins (e.g. jekyll-image-links reading map YAML from
    # site.source) see the same paths as in-repo content.
    #
    # Site-owned real files always win. Managed symlinks are refreshed each run.
    class Stager
      GITIGNORE_BEGIN = "# BEGIN jekyll-scry-content"
      GITIGNORE_END = "# END jekyll-scry-content"
      STATE_FILE = ".scry-staged"

      def initialize(site, manifests)
        @site = site
        @manifests = manifests
        @source = site.source
      end

      def stage!
        desired = collect_desired_links
        previous = read_state
        stale = previous - desired.keys

        stale.each { |rel| remove_managed!(rel) }

        desired.each do |rel, target|
          ensure_link!(rel, target)
        end

        write_state(desired.keys.sort)
        update_gitignore!(desired.keys.sort)

        return if desired.empty?

        Jekyll.logger.info(
          "ScryContent:",
          "staged #{desired.length} path(s) from #{@manifests.map(&:describe).join(', ')}"
        )
      end

      private

      def expand_glob(glob)
        # `docs/**` is easier to write in manifests; Ruby glob needs a filename.
        glob.end_with?("/**") ? "#{glob}/*" : glob
      end

      def collect_desired_links
        desired = {}

        @manifests.each do |manifest|
          root = Pathname.new(manifest.content_root)
          next unless root.directory?

          manifest.include_globs.each do |glob|
            pattern = expand_glob(glob)
            Dir.glob(root.join(pattern).to_s, File::FNM_DOTMATCH).each do |absolute|
              next unless File.file?(absolute)

              rel = Pathname.new(absolute).relative_path_from(root).to_s
              next if manifest.skip_stage?(rel)

              if desired.key?(rel) && desired[rel] != absolute
                Jekyll.logger.warn(
                  "ScryContent:",
                  "path conflict for #{rel}; keeping #{desired[rel]}"
                )
                next
              end

              desired[rel] = absolute
            end
          end
        end

        desired
      end

      def ensure_link!(rel, target)
        dest = File.join(@source, rel)

        if File.exist?(dest) || File.symlink?(dest)
          if managed_symlink?(dest)
            current = File.expand_path(File.readlink(dest), File.dirname(dest))
            return if current == File.expand_path(target)

            File.unlink(dest)
          else
            Jekyll.logger.warn(
              "ScryContent:",
              "site file wins, skipping gem path #{rel}"
            )
            return
          end
        end

        FileUtils.mkdir_p(File.dirname(dest))
        File.symlink(target, dest)
      end

      def remove_managed!(rel)
        dest = File.join(@source, rel)
        # Paths recorded in .scry-staged were created by us; remove if still a symlink.
        return unless File.symlink?(dest)

        File.unlink(dest)
        prune_empty_dirs!(File.dirname(dest))
      end

      def managed_symlink?(dest)
        return false unless File.symlink?(dest)

        target = begin
          File.expand_path(File.readlink(dest), File.dirname(dest))
        rescue Errno::ENOENT, Errno::EINVAL
          return false
        end

        @manifests.any? do |manifest|
          target.start_with?("#{manifest.content_root}/")
        end
      end

      def prune_empty_dirs!(dir)
        source_real = File.expand_path(@source)
        current = File.expand_path(dir)

        while current.start_with?(source_real) && current != source_real
          begin
            Dir.rmdir(current)
          rescue Errno::ENOTEMPTY, Errno::ENOENT
            break
          end
          current = File.dirname(current)
        end
      end

      def state_path
        File.join(@source, STATE_FILE)
      end

      def read_state
        return [] unless File.file?(state_path)

        File.read(state_path).lines.map(&:strip).reject(&:empty?)
      end

      def write_state(paths)
        if paths.empty?
          FileUtils.rm_f(state_path)
          return
        end

        File.write(state_path, "#{paths.join("\n")}\n")
      end

      def update_gitignore!(paths)
        gitignore = File.join(@source, ".gitignore")
        return unless File.file?(gitignore) || !paths.empty?

        File.write(gitignore, "") unless File.file?(gitignore)
        original = File.read(gitignore)

        block = [
          GITIGNORE_BEGIN,
          "# Symlinks staged from content gems — do not commit",
          STATE_FILE,
          *paths,
          GITIGNORE_END
        ].join("\n")

        updated =
          if paths.empty?
            original.sub(
              /\n*#{Regexp.escape(GITIGNORE_BEGIN)}.*?#{Regexp.escape(GITIGNORE_END)}\n*/m,
              "\n"
            )
          elsif original.include?(GITIGNORE_BEGIN) && original.include?(GITIGNORE_END)
            original.sub(
              /#{Regexp.escape(GITIGNORE_BEGIN)}.*?#{Regexp.escape(GITIGNORE_END)}/m,
              block
            )
          else
            "#{original.rstrip}\n\n#{block}\n"
          end

        File.write(gitignore, updated) if updated != original
      end
    end
  end
end
