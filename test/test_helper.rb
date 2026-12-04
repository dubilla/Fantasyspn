ENV['RAILS_ENV'] ||= 'test'
require File.expand_path('../../config/environment', __FILE__)
require 'rails/test_help'

class ActiveSupport::TestCase
  # Setup all fixtures in test/fixtures/*.yml for all tests in alphabetical order.
  fixtures :all

  # Makes PostMailer raise for owners matching `to`, with no retry delay.
  def fail_deliveries(to:)
    PostDelivery.retry_delay = 0
    original = PostMailer.method(:with)
    PostMailer.define_singleton_method(:with) do |params|
      raise Net::SMTPFatalError, "550 rejected" if to.call(params[:owner])
      original.call(params)
    end
    yield
  ensure
    PostMailer.singleton_class.send(:remove_method, :with)
    PostDelivery.retry_delay = 2.seconds
  end
end

class ActionDispatch::IntegrationTest
  def fail_deliveries(...)
    ActiveSupport::TestCase.instance_method(:fail_deliveries).bind_call(self, ...)
  end
end
