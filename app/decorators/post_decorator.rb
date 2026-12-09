class PostDecorator < Draper::Decorator
  SANITIZER = Rails::HTML::Sanitizer.best_supported_vendor.safe_list_sanitizer
  ALLOWED_TAGS = SANITIZER.allowed_tags + %w[table thead tbody tfoot tr th td caption u s figure figcaption]
  ALLOWED_ATTRIBUTES = SANITIZER.allowed_attributes + %w[colspan rowspan]

  delegate_all

  def content_html
    SANITIZER.new.sanitize(PostMarkdown.render(content), tags: ALLOWED_TAGS, attributes: ALLOWED_ATTRIBUTES).html_safe
  end

  def content_text
    PostMarkdown.plain_text(content)
  end

  def dateline
    published_at&.in_time_zone&.strftime("%b %-d, %Y")
  end
end
