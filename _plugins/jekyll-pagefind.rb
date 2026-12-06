# frozen_string_literal: true

require "pagefind"

module JekyllPagefind
  module Hooks
    CONFIG_KEY = "pagefind"
    OUTPUT_SUBDIR_KEY = "output_subdir"
    DEFAULT_OUTPUT_SUBDIR = "pagefind"
    FRONT_MATTER_KEY = "pagefind"

    class << self
      include Jekyll::Filters::URLFilters

      def index(site)
        # `relative_url` reads the site from `@context`.
        @context = Liquid::Context.new({}, {}, { :site => site })
        config = site.config[CONFIG_KEY] || {}
        options = config.except(OUTPUT_SUBDIR_KEY).transform_keys(&:to_sym)
        Pagefind::Index.open(
          **options,
          output_path: site.in_dest_dir(output_subdir(site))
        ) do |index|
          documents(site).each do |document|
            next unless Jekyll::Page::HTML_EXTENSIONS.include?(document.output_ext)
            next unless document.write?
            next if document.data[FRONT_MATTER_KEY] == false

            index.add_html_file(content: document.output, url: relative_url(document.url))
          end
        end
      end

      def output_subdir(site)
        (site.config[CONFIG_KEY] || {})[OUTPUT_SUBDIR_KEY] || DEFAULT_OUTPUT_SUBDIR
      end

      private

      def documents(site)
        [site.pages, site.collections.values.map(&:docs)].flatten
      end
    end
  end

  module Filters
    include Jekyll::Filters::URLFilters

    def pagefind_url(input)
      relative_url("#{Hooks.output_subdir(@context.registers[:site])}/#{input}")
    end
  end
end

# This is `:post_write`, not `:post_render`, because Jekyll cleans up the
# destination directory between the two and would remove the index.
Jekyll::Hooks.register :site, :post_write do |site|
  JekyllPagefind::Hooks.index(site)
end

Liquid::Template.register_filter(JekyllPagefind::Filters)
