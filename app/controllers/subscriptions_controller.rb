class SubscriptionsController < ApplicationController
  skip_forgery_protection only: :destroy

  before_action :set_owner
  after_action { response.headers['X-Robots-Tag'] = 'noindex'; response.headers['Referrer-Policy'] = 'no-referrer' }

  def show
  end

  def update
    @owner.resubscribe!
    redirect_to subscription_path(params[:token])
  end

  def destroy
    @owner.unsubscribe!
    if request.post?
      head :ok
    else
      redirect_to subscription_path(params[:token])
    end
  end

  private

  def set_owner
    @owner = Owner.find_by_token_for(:unsubscribe, params[:token])
    raise ActiveRecord::RecordNotFound unless @owner
  end
end
