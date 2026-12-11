require "json"
require "net/http"

module Wrapup
  class DraftsApi
    class Error < StandardError; end

    def initialize(url:, token:)
      @url = url
      @token = token
    end

    def league
      send_request(Net::HTTP::Get.new(URI.join(@url, "/api/league"), headers))
    end

    def update_league(wrapup_guide:)
      request = Net::HTTP::Patch.new(URI.join(@url, "/api/league"), headers.merge("Content-Type" => "application/json"))
      request.body = JSON.generate(league: { wrapup_guide: wrapup_guide })
      send_request(request)
    end

    def posts(limit: 10)
      uri = URI.join(@url, "/api/posts")
      uri.query = URI.encode_www_form(limit: limit)
      send_request(Net::HTTP::Get.new(uri, headers))
    end

    def create(title:, content:, facts: nil)
      request = Net::HTTP::Post.new(URI.join(@url, "/api/posts"), headers.merge("Content-Type" => "application/json"))
      request.body = JSON.generate(post: { title: title, content: content, facts: facts }.compact)
      send_request(request)
    end

    def report_failure(message:)
      request = Net::HTTP::Post.new(URI.join(@url, "/api/drafting_failures"), headers.merge("Content-Type" => "application/json"))
      request.body = JSON.generate(failure: { message: Wrapup.utf8(message) })
      send_request(request)
    end

    private

    def headers = { "Authorization" => "Bearer #{@token}" }

    def send_request(request)
      uri = request.uri
      response = Net::HTTP.start(uri.host, uri.port, use_ssl: uri.scheme == "https", open_timeout: 30, read_timeout: 180) { |http| http.request(request) }
      raise Error, "Drafts API returned #{response.code}: #{response.body.to_s[0, 300]}" unless response.is_a?(Net::HTTPSuccess)

      JSON.parse(response.body)
    rescue SocketError, Timeout::Error, SystemCallError, OpenSSL::SSL::SSLError => e
      raise Error, "Couldn't reach the drafts API: #{e.class}: #{e.message}"
    end
  end
end
