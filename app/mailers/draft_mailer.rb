class DraftMailer < ApplicationMailer
  layout "commissioner_mailer"

  def ready
    @post = params[:post]
    @admin_url = trestle.posts_admin_url(@post)
    mail(to: params[:administrator].email, subject: "Draft ready: #{@post.title}")
  end

  def failed
    @message = params[:message]
    @new_post_url = trestle.new_posts_admin_url
    mail(to: params[:administrator].email, subject: "No wrapup draft for #{Date.current.strftime("%b %-d")}")
  end
end
