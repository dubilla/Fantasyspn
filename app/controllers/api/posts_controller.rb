module Api
  class PostsController < ActionController::API
    include ActionController::HttpAuthentication::Token::ControllerMethods

    before_action :authenticate

    def create
      season = Season.current
      unless season
        render json: { errors: ["Add a season before sending drafts"] }, status: :unprocessable_content
        return
      end

      existing = season.posts.where(drafted_by_claude: true, published_at: nil, title: post_params[:title]).first
      if existing
        render json: { id: existing.id, admin_url: admin_url(existing), commissioner_emailed: false, duplicate: true }, status: :ok
        return
      end

      post = season.posts.new(post_params.merge(published_at: nil, drafted_by_claude: true))
      unless post.save
        render json: { errors: post.errors.full_messages }, status: :unprocessable_content
        return
      end

      render json: { id: post.id, admin_url: admin_url(post), commissioner_emailed: notify_commissioners(post) }, status: :created
    end

    private

    def post_params
      @post_params ||= params.expect(post: [:title, :content]).to_h.transform_values { |value| value.to_s.delete("\u0000") }.with_indifferent_access
    end

    def admin_url(post)
      trestle.posts_admin_url(post, **ActionMailer::Base.default_url_options)
    end

    def authenticate
      expected = ENV["DRAFTS_API_TOKEN"].to_s
      authenticated = authenticate_with_http_token do |token|
        expected.present? && ActiveSupport::SecurityUtils.secure_compare(token, expected)
      end
      head :unauthorized unless authenticated
    end

    def notify_commissioners(post)
      results = Administrator.find_each.map do |administrator|
        DraftMailer.with(post: post, administrator: administrator).ready.deliver_now
        true
      rescue StandardError => e
        Rails.logger.error("Draft-ready email for post #{post.id} to administrator #{administrator.id} failed: #{e.class}: #{e.message}")
        false
      end
      results.any? && results.all?
    end
  end
end
