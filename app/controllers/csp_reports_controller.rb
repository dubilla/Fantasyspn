class CspReportsController < ApplicationController
  skip_forgery_protection

  MAX_BODY = 16.kilobytes
  MAX_REPORTS = 5
  EXTENSION_SCHEMES = /\A(chrome|moz|safari-web|ms-browser)-extension:/

  def create
    reports.first(MAX_REPORTS).each do |report|
      next if from_extension?(report)

      line = "CSP violation: #{field(report, 'effective-directive', 'violated-directive')} " \
             "blocked #{field(report, 'blocked-uri', 'blocked-url')} " \
             "on #{field(report, 'document-uri', 'document-url')}"
      source = field(report, "source-file")
      line += " (#{source}:#{field(report, 'line-number')})" if source.present?
      Rails.logger.warn(line)
    end
    head :no_content
  end

  private

  # Browsers send either a report-uri body ({"csp-report": {...}}) or a Reporting API array.
  def reports
    body = JSON.parse(request.body.read(MAX_BODY).to_s)
    entries = case body
              when Array then body.grep(Hash).map { |entry| entry["body"] }
              when Hash then [body["csp-report"]]
              else []
              end
    entries.grep(Hash).map { |entry| entry.transform_keys { |key| key.to_s.underscore.dasherize } }
  rescue JSON::ParserError
    Rails.logger.warn("CSP report unreadable")
    []
  end

  def field(report, *keys)
    value = keys.lazy.map { |key| report[key] }.find(&:present?)
    value.to_s.scrub.gsub(/[^[:print:]]/, " ").truncate(200)
  end

  def from_extension?(report)
    [field(report, "blocked-uri", "blocked-url"), field(report, "source-file")].any? { |value| value.match?(EXTENSION_SCHEMES) }
  end
end
