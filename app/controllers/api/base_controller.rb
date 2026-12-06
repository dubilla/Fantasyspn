module Api
  class BaseController < ActionController::API
    include ActionController::HttpAuthentication::Token::ControllerMethods

    before_action :authenticate

    private

    def authenticate
      expected = ENV["DRAFTS_API_TOKEN"].to_s
      authenticated = authenticate_with_http_token do |token|
        expected.present? && ActiveSupport::SecurityUtils.secure_compare(token, expected)
      end
      head :unauthorized unless authenticated
    end
  end
end
