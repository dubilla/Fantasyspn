class PostMailer < ApplicationMailer
  def new
    @post = params[:post].decorate
    owner = params[:owner]
    if owner.persisted?
      @unsubscribe_url = subscription_url(owner.generate_token_for(:unsubscribe))
      headers["List-Unsubscribe"] = "<#{@unsubscribe_url}>"
      headers["List-Unsubscribe-Post"] = "List-Unsubscribe=One-Click"
    end
    mail(to: owner.email, subject: self.class.subject_for(@post))
  end

  def test_copy
    @post = params[:post].decorate
    mail(to: params[:administrator].email, subject: "[Test] #{self.class.subject_for(@post)}", template_name: "new")
  end

  def self.subject_for(post)
    "#{Rails.configuration.x.league_name}: #{post.title}"
  end
end
