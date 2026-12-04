source 'https://rubygems.org'
ruby "3.3.14"

# Bundle edge Rails instead: gem 'rails', github: 'rails/rails'
gem 'rails', '~> 7.1.5'
# Use postgres as the database for Active Record
gem 'pg', '~> 1.1'
gem 'puma', '~> 6.4'
# Use SCSS for stylesheets
gem 'sass-rails', '~> 6.0'
gem 'trestle', '~> 0.9.9'
gem 'trestle-simplemde'
gem 'trestle-auth', '~> 0.4.4'
gem 'redcarpet'
gem 'draper'
gem 'bootstrap', '~> 4.6'
gem 'bootsnap'
gem 'aws-sdk-s3', '~> 1.48', require: false
gem 'image_processing', '~> 1.2'
gem 'mini_magick', '~> 4.13'
gem 'premailer-rails'
gem 'nokogiri'
# json 3 breaks ActiveSupport 7.0's JSON encoding
gem 'json', '~> 2.7'

# Use ActiveModel has_secure_password
# gem 'bcrypt', '~> 3.1.7'

# Use Unicorn as the app server
# gem 'unicorn'

# Use Capistrano for deployment
# gem 'capistrano-rails', group: :development

group :development, :test do
  # minitest 6 breaks the Rails 7.0 test runner
  gem 'minitest', '~> 5.25'
  # Call 'byebug' anywhere in the code to stop execution and get a debugger console
  gem 'byebug'
end

group :development do
  # Access an IRB console on exception pages or by using <%= console %> in views
  gem 'web-console', '>= 4.1'

  gem 'listen'
  gem 'letter_opener_web', '~> 2.0'
end

