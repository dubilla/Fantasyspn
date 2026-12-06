require "json"
require "net/http"

module Wrapup
  class DraftsApi
    class Error < StandardError; end

    def initialize(url:, token:)
      @uri = URI.join(url, "/api/posts")
      @token = token
    end

    def create(title:, content:)
      request = Net::HTTP::Post.new(@uri, "Content-Type" => "application/json", "Authorization" => "Bearer #{@token}")
      request.body = JSON.generate(post: { title: title, content: content })
      response = Net::HTTP.start(@uri.host, @uri.port, use_ssl: @uri.scheme == "https", open_timeout: 30, read_timeout: 180) { |http| http.request(request) }
      raise Error, "Drafts API returned #{response.code}: #{response.body.to_s[0, 300]}" unless response.is_a?(Net::HTTPSuccess)

      JSON.parse(response.body)
    rescue SocketError, Timeout::Error, SystemCallError, OpenSSL::SSL::SSLError => e
      raise Error, "Couldn't reach the drafts API: #{e.class}: #{e.message}"
    end
  end
end
