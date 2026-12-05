class DraftMailer < ApplicationMailer
  layout "commissioner_mailer"

  def ready
    @post = params[:post]
    @admin_url = trestle.posts_admin_url(@post)
    mail(to: params[:administrator].email, subject: "Draft ready: #{@post.title}")
  end
end
