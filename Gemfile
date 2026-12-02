source 'https://rubygems.org'
ruby "2.7.8"

# Bundle edge Rails instead: gem 'rails', github: 'rails/rails'
gem 'rails', '~> 6.1.7'
# Use postgres as the database for Active Record
gem 'pg', '~> 1.1'
gem 'puma', '~> 6.4'
# Use SCSS for stylesheets
gem 'sass-rails', '~> 5.0'
gem 'trestle', '~> 0.9.9'
gem 'trestle-simplemde'
gem 'trestle-auth', '~> 0.4.4'
gem 'redcarpet'
gem 'draper'
gem 'bootstrap', '~> 4.1.3'
gem 'bootsnap'
gem 'aws-sdk-s3', '~> 1.48', require: false
gem 'image_processing', '~> 1.2'
gem 'mini_magick', '~> 4.13'
gem 'premailer-rails'
gem 'nokogiri'

# Use ActiveModel has_secure_password
# gem 'bcrypt', '~> 3.1.7'

# Use Unicorn as the app server
# gem 'unicorn'

# Use Capistrano for deployment
# gem 'capistrano-rails', group: :development

group :development, :test do
  # Call 'byebug' anywhere in the code to stop execution and get a debugger console
  gem 'byebug'
end

group :development do
  # Access an IRB console on exception pages or by using <%= console %> in views
  gem 'web-console', '>= 4.1'

  # Spring speeds up development by keeping your application running in the background. Read more: https://github.com/rails/spring
  gem 'spring'
  gem 'listen'
  gem 'letter_opener_web', '~> 2.0'
end

# 1.3.5+ stops requiring logger, which Rails < 7.1 relies on
gem 'concurrent-ruby', '1.3.4'
