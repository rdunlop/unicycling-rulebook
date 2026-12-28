# One rule for text which people have entered:
# - Fields written in the rich text editor are sanitized and shown as HTML (editor_html).
# - All other text is never treated as safe HTML (plain_text_html).
module ApplicationHelper
  EDITOR_TAGS = %w[
    a address b big blockquote br caption cite code col colgroup del div em font h1 h2 h3 h4 h5 h6 hr i ins
    li ol p pre q s small span strike strong sub sup table tbody td tfoot th thead tr u ul
  ].freeze

  EDITOR_ATTRIBUTES = %w[
    align border cellpadding cellspacing cite class color colspan compact datetime face height href id rel rev
    rowspan size start style target title type value width
  ].freeze

  # Removes disallowed tags but keeps their text, except where the content is code rather than text.
  class EditorScrubber < Rails::HTML::PermitScrubber
    def initialize
      super
      self.tags = EDITOR_TAGS
      self.attributes = EDITOR_ATTRIBUTES
    end

    def scrub(node)
      return super unless %w[script style].include?(node.name)

      node.remove
      STOP
    end
  end

  def editor_html(html)
    # Safe to mark as HTML: it has just been sanitized.
    # rubocop:disable Rails/OutputSafety
    Rails::HTML5::SafeListSanitizer.new.sanitize(html.to_s, scrubber: EditorScrubber.new).to_s.html_safe
    # rubocop:enable Rails/OutputSafety
  rescue ArgumentError
    # The HTML5 parser refuses very deeply nested content: show the source as text instead.
    ERB::Util.html_escape(html.to_s)
  end

  # Editor content for plain text e-mail. The result is NOT safe to use in HTML.
  def editor_text(html)
    Nokogiri::HTML5.fragment(editor_html(html).to_str).text
  end

  # Text from a plain field, escaped, keeping its line breaks.
  def plain_text_html(text)
    safe_join(text.to_s.split(/\r\n|\r|\n/, -1), tag.br)
  end
end
