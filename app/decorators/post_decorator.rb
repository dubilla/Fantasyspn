class PostDecorator < Draper::Decorator
  SANITIZER = Rails::HTML::Sanitizer.best_supported_vendor.safe_list_sanitizer
  ALLOWED_TAGS = SANITIZER.allowed_tags + %w[table thead tbody tfoot tr th td caption u s figure figcaption]
  ALLOWED_ATTRIBUTES = SANITIZER.allowed_attributes + %w[colspan rowspan]

  delegate_all

  def content_html
    html = Redcarpet::Markdown.new(Redcarpet::Render::HTML.new).render(content.to_s)
    SANITIZER.new.sanitize(html, tags: ALLOWED_TAGS, attributes: ALLOWED_ATTRIBUTES).html_safe
  end
end
