class PostMailerPreview < ActionMailer::Preview
  def new
    PostMailer.with(post: Post.first, owner: Owner.first).new
  end
end
