class PostMailer < ApplicationMailer
  def new
    @post = params[:post].decorate
    mail(to: params[:owner].email, subject: "NBANHBL: #{@post.title}")
  end
end
