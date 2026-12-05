require_relative 'boot'

require 'rails/all'

# Require the gems listed in Gemfile, including any gems
# you've limited to :test, :development, or :production.
Bundler.require(*Rails.groups)

module Fantasyspn
  class Application < Rails::Application
    # Initialize configuration defaults for Rails 7.2.
    config.load_defaults 7.2

    config.yjit = false

    config.time_zone = "Eastern Time (US & Canada)"

    config.x.league_name = "NBANHBL"

    config.active_job.queue_adapter = :async
    config.active_storage.variant_processor = :mini_magick
    config.active_storage.web_image_content_types = %w[image/png image/jpeg image/gif]

    # Settings in config/environments/* take precedence over those specified here.
    # Application configuration can go into files in config/initializers
    # -- all .rb files in that directory are automatically loaded after loading
    # the framework and any gems in your application.
  end
end
