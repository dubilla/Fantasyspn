class DraftMailer < ApplicationMailer
  layout "commissioner_mailer"

  def ready
    @post = params[:post]
    @admin_url = trestle.posts_admin_url(@post)
    mail(to: params[:administrator].email, subject: "Your wrapup draft is ready to edit: #{@post.title}")
  end
end
