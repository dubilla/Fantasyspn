module Api
  class BaseController < ActionController::API
    include ActionController::HttpAuthentication::Token::ControllerMethods

    before_action :authenticate

    private

    def notify_commissioners(description)
      results = Administrator.find_each.map do |administrator|
        yield(administrator).deliver_now
        true
      rescue StandardError => e
        Rails.logger.error("#{description} email to administrator #{administrator.id} failed: #{e.class}: #{e.message}")
        false
      end
      results.any? && results.all?
    end

    def authenticate
      expected = ENV["DRAFTS_API_TOKEN"].to_s
      authenticated = authenticate_with_http_token do |token|
        expected.present? && ActiveSupport::SecurityUtils.secure_compare(token, expected)
      end
      head :unauthorized unless authenticated
    end
  end
end
