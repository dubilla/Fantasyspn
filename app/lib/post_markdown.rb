class PostMarkdown < Redcarpet::Render::HTML
  include ERB::Util

  Line = Data.define(:team, :record, :score)

  SCORE_FENCE = /^ {0,3}(`{3,}|~{3,})score[ \t]*\n(.*?)^ {0,3}\1[ \t]*$/im
  SECTION_HEADING = /(\A|\n\n)\*\*([^*\n]{1,60}?)\*\*:?[ \t]*(?=\n\n|\n?\z)/

  def self.render(markdown)
    Redcarpet::Markdown.new(new, fenced_code_blocks: true).render(headings(normalize(markdown)))
  end

  def self.plain_text(markdown)
    normalize(markdown).gsub(SCORE_FENCE) do
      lines = score_lines(Regexp.last_match(2))
      if lines
        lines.map { |line| [line.team, ("(#{line.record})" if line.record), line.score].compact.join(" ") }.join("\n")
      else
        Regexp.last_match(0)
      end
    end
  end

  def self.normalize(markdown)
    markdown.to_s.gsub(/\r\n?/, "\n")
  end

  def self.headings(markdown)
    markdown.gsub(SECTION_HEADING) do
      text = Regexp.last_match(2).strip.delete_suffix(":").strip
      if text.empty? || text.match?(/[.!?]\z/)
        Regexp.last_match(0)
      else
        "#{Regexp.last_match(1)}## #{text}"
      end
    end
  end

  def self.score_lines(code)
    lines = code.lines.map(&:strip).reject(&:empty?).map do |line|
      fields = line.split("|").map(&:strip)
      return nil unless fields.size.in?([2, 3]) && fields.last.match?(/\A\d[\d,]*(\.\d+)?\z/) && fields.first.present?
      Line.new(team: fields.first, record: (fields[1] if fields.size == 3).presence, score: fields.last)
    end
    lines if lines.size >= 2
  end

  def block_code(code, language)
    lines = self.class.score_lines(code) if language.to_s.casecmp?("score")
    return %(<pre><code#{%( class="#{h(language)}") if language.present?}>#{h(code)}</code></pre>\n) unless lines

    scores = lines.map { |line| line.score.delete(",").to_f }
    top = scores.max
    winner = scores.count(top) == 1
    rows = lines.each_with_index.map do |line, i|
      classes = [scores[i] == top && winner ? "scoreboard-winner" : "scoreboard-loser"]
      classes << "scoreboard-divided" unless i == lines.size - 1
      record = %( <span class="scoreboard-record">#{h(line.record)}</span>) if line.record
      %(<tr class="#{classes.join(" ")}"><td class="scoreboard-team">#{h(line.team)}#{record}</td><td class="scoreboard-score">#{h(line.score)}</td></tr>)
    end
    %(<table class="scoreboard">#{rows.join}</table>\n)
  end
end
