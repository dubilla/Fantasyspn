require 'test_helper'

class CspReportsControllerTest < ActionDispatch::IntegrationTest
  test "pages carry the policy in report-only mode" do
    get root_path

    policy = response.headers["Content-Security-Policy-Report-Only"]
    assert_match(/default-src 'self'/, policy)
    assert_match(/report-uri \/csp_reports/, policy)
    assert_nil response.headers["Content-Security-Policy"]
  end

  test "a report-uri report is logged" do
    report = { "csp-report" => { "document-uri" => "https://fantasyspn.fly.dev/", "violated-directive" => "img-src", "effective-directive" => "img-src", "blocked-uri" => "https://example.org/x.png" } }

    assert_logged("CSP violation: img-src blocked https://example.org/x.png on https://fantasyspn.fly.dev/") do
      post csp_reports_path, params: report.to_json, headers: { "Content-Type" => "application/csp-report" }
    end
    assert_response :no_content
  end

  test "a Reporting API report is logged" do
    report = [{ "type" => "csp-violation", "body" => { "documentURL" => "https://fantasyspn.fly.dev/admin", "effectiveDirective" => "script-src-elem", "blockedURL" => "inline" } }]

    assert_logged("CSP violation: script-src-elem blocked inline on https://fantasyspn.fly.dev/admin") do
      post csp_reports_path, params: report.to_json, headers: { "Content-Type" => "application/reports+json" }
    end
    assert_response :no_content
  end

  test "malformed or oddly shaped reports are ignored" do
    ["not json", "null", "true", "5", "[null]", "[1, 2]", "[[1]]", '{"csp-report": 5}', "[" * 600, "x" * 40.kilobytes].each do |body|
      post csp_reports_path, params: body, headers: { "Content-Type" => "application/csp-report" }

      assert_response :no_content, "for #{body.truncate(20)}"
    end
  end

  test "a report can't forge log lines or flood the log" do
    report = { "csp-report" => { "effective-directive" => "img-src\nE, [2026] ERROR -- : forged\e[31m" + "x" * 15_000, "blocked-uri" => { "a" => 1 }, "document-uri" => "https://fantasyspn.fly.dev/" } }

    output = capture_log do
      post csp_reports_path, params: report.to_json, headers: { "Content-Type" => "application/csp-report" }
    end
    line = output.lines.grep(/CSP violation/).sole

    assert_equal 1, output.lines.count
    assert_operator line.length, :<, 700
    assert_no_match(/\e/, line)
  end

  test "the log names the script that broke the policy" do
    report = { "csp-report" => { "effective-directive" => "script-src-elem", "blocked-uri" => "inline", "document-uri" => "https://fantasyspn.fly.dev/admin/posts/3", "source-file" => "https://fantasyspn.fly.dev/assets/trestle/admin.js", "line-number" => 12 } }

    assert_logged("(https://fantasyspn.fly.dev/assets/trestle/admin.js:12)") do
      post csp_reports_path, params: report.to_json, headers: { "Content-Type" => "application/csp-report" }
    end
  end

  test "reports caused by browser extensions are dropped" do
    report = { "csp-report" => { "effective-directive" => "script-src-elem", "blocked-uri" => "chrome-extension://abc/inject.js", "document-uri" => "https://fantasyspn.fly.dev/" } }

    output = capture_log do
      post csp_reports_path, params: report.to_json, headers: { "Content-Type" => "application/csp-report" }
    end
    assert_empty output
  end

  private

  def assert_logged(line, &block)
    assert_includes capture_log(&block), line
  end

  def capture_log
    output = StringIO.new
    original = Rails.logger
    Rails.logger = ActiveSupport::Logger.new(output)
    yield
    output.string.lines.grep_v(/\A(Started|Processing|Completed) /).join
  ensure
    Rails.logger = original
  end
end
