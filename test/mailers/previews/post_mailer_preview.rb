class PostMailerPreview < ActionMailer::Preview
  def new
    PostMailer.with(post: Post.first, owner: Owner.first).new
  end

  def test_copy
    PostMailer.with(post: Post.first, administrator: Administrator.first).test_copy
  end
end
