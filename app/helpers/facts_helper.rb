module FactsHelper
  def facts_label(key)
    key.to_s.humanize
  end

  def facts_value(value)
    case value
    when Hash then facts_pairs(value)
    when Array then facts_list(value)
    when nil, "" then content_tag(:span, "—", class: "text-muted")
    else value.to_s
    end
  end

  def facts_scalar?(value)
    !value.is_a?(Hash) && !value.is_a?(Array)
  end

  private

  def facts_pairs(hash)
    content_tag(:dl, class: "facts-pairs") do
      safe_join(hash.map { |key, value| content_tag(:dt, facts_label(key)) + content_tag(:dd, facts_nested(key, value)) })
    end
  end

  def facts_nested(key, value)
    return facts_value(value) unless value.is_a?(Array) && value.any? { |item| !facts_scalar?(item) }

    content_tag(:details) { content_tag(:summary, "#{facts_label(key)} (#{value.size})") + facts_value(value) }
  end

  def facts_list(items)
    if items.empty?
      content_tag(:span, "None", class: "text-muted")
    elsif items.all? { |item| facts_scalar?(item) }
      safe_join(items.map { |item| facts_value(item) }, ", ")
    elsif items.all? { |item| item.is_a?(Hash) && item.values.all? { |value| facts_scalar?(value) } }
      facts_table(items)
    else
      content_tag(:ol, class: "facts-items") { safe_join(items.map { |item| content_tag(:li, facts_value(item)) }) }
    end
  end

  def facts_table(rows)
    keys = rows.flat_map(&:keys).uniq
    content_tag(:div, class: "table-responsive") do
      content_tag(:table, class: "table table-sm facts-table") do
        content_tag(:thead, content_tag(:tr, safe_join(keys.map { |key| content_tag(:th, facts_label(key)) }))) +
          content_tag(:tbody, safe_join(rows.map { |row| content_tag(:tr, safe_join(keys.map { |key| content_tag(:td, facts_value(row[key])) })) }))
      end
    end
  end
end
