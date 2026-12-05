class PostMailer < ApplicationMailer
  def new
    @post = params[:post].decorate
    mail(to: params[:owner].email, subject: self.class.subject_for(@post))
  end

  def test_copy
    @post = params[:post].decorate
    mail(to: params[:administrator].email, subject: "[Test] #{self.class.subject_for(@post)}", template_name: "new")
  end

  def self.subject_for(post)
    "#{Rails.configuration.x.league_name}: #{post.title}"
  end
end
