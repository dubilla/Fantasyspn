class DraftMailerPreview < ActionMailer::Preview
  def ready
    DraftMailer.with(post: Post.first, administrator: Administrator.first).ready
  end

  def failed
    DraftMailer.with(message: "ESPN returned 401: the ESPN_S2 and ESPN_SWID cookies have probably expired", administrator: Administrator.first).failed
  end
end
