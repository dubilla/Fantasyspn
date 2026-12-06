require "minitest/autorun"
require_relative "../../script/wrapup/lib/wrapup"

class WrapupWriterTest < Minitest::Test
  FACTS = { "week" => 2, "standings" => [] }.freeze

  def writer(command, timeout: 5)
    Wrapup::Writer.new(command: command, guide: "Guide", examples: [["Week 1", "Old wrapup"]], timeout: timeout)
  end

  def test_returns_the_commands_output_for_the_prompt
    text = writer(%(ruby -e 'p = STDIN.read; print p.include?("Old wrapup") && p.include?("\\"week\\": 2") ? "Draft" : "missing"')).draft(FACTS)

    assert_equal "Draft", text
  end

  def test_a_large_prompt_to_a_command_that_ignores_it_fails_cleanly
    error = assert_raises(Wrapup::Writer::Error) { writer("true").draft(FACTS.merge("pad" => "x" * 200_000)) }

    assert_match "returned nothing", error.message
  end

  def test_a_failing_command_reports_its_error
    error = assert_raises(Wrapup::Writer::Error) { writer(%(ruby -e 'warn "auth expired"; exit 3')).draft(FACTS) }

    assert_match "(3): auth expired", error.message
  end

  def test_a_hung_command_is_killed
    started = Time.now
    error = assert_raises(Wrapup::Writer::Error) { writer(%(ruby -e 'trap("TERM") {}; sleep 30'), timeout: 1).draft(FACTS) }

    assert_match "timed out", error.message
    assert_operator Time.now - started, :<, 15
  end

  def test_a_missing_command_is_reported
    assert_raises(Wrapup::Writer::Error) { writer("no-such-llm-command").draft(FACTS) }
  end
end
