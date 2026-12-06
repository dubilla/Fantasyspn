require 'test_helper'

class Api::LeaguesControllerTest < ActionDispatch::IntegrationTest
  TOKEN = "test-drafts-token"

  setup do
    @original_token = ENV["DRAFTS_API_TOKEN"]
    ENV["DRAFTS_API_TOKEN"] = TOKEN
  end

  teardown { ENV["DRAFTS_API_TOKEN"] = @original_token }

  test "returns the league's wrapup guide" do
    get "/api/league", headers: { "Authorization" => "Bearer #{TOKEN}" }

    assert_response :success
    assert_equal({ "name" => "NBANHBL", "wrapup_guide" => "Three featured games, then everyone else." }, response.parsed_body)
  end

  test "rejects a missing token" do
    get "/api/league"

    assert_response :unauthorized
  end

  test "rejects a wrong token" do
    get "/api/league", headers: { "Authorization" => "Bearer nope" }

    assert_response :unauthorized
  end
end
