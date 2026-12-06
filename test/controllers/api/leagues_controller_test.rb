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

  test "updates the league's wrapup guide" do
    patch "/api/league", params: { league: { wrapup_guide: "Lead with Sunday.", name: "Renamed" } }, headers: { "Authorization" => "Bearer #{TOKEN}" }, as: :json

    assert_response :success
    assert_equal "Lead with Sunday.", leagues(:nbanhbl).reload.wrapup_guide
    assert_equal "NBANHBL", leagues(:nbanhbl).name
    assert_equal "Lead with Sunday.", response.parsed_body["wrapup_guide"]
  end

  test "an update needs the token" do
    patch "/api/league", params: { league: { wrapup_guide: "Lead with Sunday." } }, as: :json

    assert_response :unauthorized
    assert_equal "Three featured games, then everyone else.", leagues(:nbanhbl).reload.wrapup_guide
  end
end
