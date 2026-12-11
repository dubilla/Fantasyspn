require "minitest/autorun"
require "socket"
require_relative "../../script/wrapup/lib/wrapup"

class WrapupDraftsApiTest < Minitest::Test
  def setup
    @server = TCPServer.new("127.0.0.1", 0)
    @requests = Queue.new
    @thread = Thread.new do
      client = @server.accept
      head = +""
      head << client.gets until head.end_with?("\r\n\r\n")
      length = head[/content-length: (\d+)/i, 1].to_i
      @requests << [head, client.read(length)]
      body = JSON.generate(id: 1, admin_url: "https://fantasyspn.test/admin/posts/1")
      client.write("HTTP/1.1 201 Created\r\nContent-Type: application/json\r\nContent-Length: #{body.bytesize}\r\nConnection: close\r\n\r\n#{body}")
      client.close
    end
    @api = Wrapup::DraftsApi.new(url: "http://127.0.0.1:#{@server.addr[1]}", token: "secret")
  end

  def teardown
    @thread.kill
    @server.close
  end

  def test_create_sends_the_facts_with_the_draft
    facts = { "week" => 7, "matchups" => [{ "winner" => "Alpha", "margin" => 12.5 }] }

    result = @api.create(title: "Week 7 Wrapup", content: "Alpha won.", facts: facts)

    head, body = @requests.pop
    assert_match %r{\APOST /api/posts }, head
    assert_match(/Authorization: Bearer secret/i, head)
    assert_equal({ "post" => { "title" => "Week 7 Wrapup", "content" => "Alpha won.", "facts" => facts } }, JSON.parse(body))
    assert_equal 1, result["id"]
  end

  def test_create_without_facts_sends_only_the_draft
    @api.create(title: "Week 7 Wrapup", content: "Alpha won.")

    _, body = @requests.pop
    assert_equal({ "post" => { "title" => "Week 7 Wrapup", "content" => "Alpha won." } }, JSON.parse(body))
  end
end
