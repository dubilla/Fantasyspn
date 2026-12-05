class DraftMailerPreview < ActionMailer::Preview
  def ready
    DraftMailer.with(post: Post.first, administrator: Administrator.first).ready
  end
end
