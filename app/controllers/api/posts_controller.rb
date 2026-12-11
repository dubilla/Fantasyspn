module Api
  class PostsController < BaseController
    DEFAULT_LIMIT = 10
    MAX_LIMIT = 50

    def index
      limit = params[:limit].present? ? params[:limit].to_i.clamp(1, MAX_LIMIT) : DEFAULT_LIMIT
      posts = Post.published.includes(:season).order(published_at: :desc, id: :desc).limit(limit)
      render json: posts.map { |post|
        { id: post.id, title: post.title, content: post.content, published_at: post.published_at.iso8601, season: post.season.name }
      }
    end

    def create
      season = Season.current
      unless season
        render json: { errors: ["Add a season before sending drafts"] }, status: :unprocessable_content
        return
      end

      existing = season.posts.where(drafted_by_agent: true, published_at: nil, title: post_params[:title]).first
      if existing
        render json: { id: existing.id, admin_url: admin_url(existing), commissioner_emailed: false, duplicate: true }, status: :ok
        return
      end

      post = season.posts.new(post_params.merge(published_at: nil, drafted_by_agent: true))
      unless post.save
        render json: { errors: post.errors.full_messages }, status: :unprocessable_content
        return
      end

      emailed = notify_commissioners("Draft-ready for post #{post.id}") { |administrator| DraftMailer.with(post: post, administrator: administrator).ready }
      render json: { id: post.id, admin_url: admin_url(post), commissioner_emailed: emailed }, status: :created
    end

    private

    def post_params
      @post_params ||= params.expect(post: [:title, :content]).to_h.transform_values { |value| value.to_s.delete("\u0000") }.with_indifferent_access
    end

    def admin_url(post)
      trestle.posts_admin_url(post, **ActionMailer::Base.default_url_options)
    end
  end
end
