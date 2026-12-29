source 'https://rubygems.org'

gem 'rails',                      '~> 7.2.4'
# Pins so `bundle update rails` doesn't pull in versions this app isn't ready for:
gem 'sprockets-rails',            '~> 3.5'    # Rails 7 no longer installs it itself
gem 'sprockets',                  '~> 3.7'    # Sprockets 4 needs app/assets/config/manifest.js
gem 'nokogiri',                   '~> 1.18.10'
gem 'bcrypt',                     '3.1.12' #'3.1.7'
gem 'capistrano',                 '~> 3.4.0'
gem 'faker',                      '~> 2.22.0'
gem 'will_paginate',              '~> 3.1'
gem 'bootstrap-will_paginate',    '~> 0.0.10'
gem 'bootstrap-sass',             '~> 3.4.1'   # 3.4 compiles with SassC; 3.2 needed Ruby Sass
gem 'sassc-rails',                '~> 2.1'     # Ruby Sass (sass-rails 5) is dead
gem 'uglifier',                   '2.5.3'
gem 'jquery-rails',               '~> 4.3'
gem 'prawn_rails',                '~> 0.0.11'
gem 'prawn-table',                '~> 0.2.2'
gem 'matrix',                     '~> 0.4.2'    # prawn needs it, and Ruby 3.1+ no longer includes it
gem 'bootstrap-datepicker-rails', '~> 1.4.0'
gem 'strong_password',            '~> 0.0.5'
gem 'twilio-ruby',                '~> 5.26.0'
gem 'pg',                         '~> 1.5.9'    # all environments: dev and test use Postgres too

group :development, :test do
  gem 'byebug',                   '~> 11.1'
  gem 'rspec-rails',              '~> 8.0'
  gem 'factory_bot_rails',        '~> 4.8.2'
  gem 'observer',                 '~> 0.1.2'    # factory_bot 4 needs it, and Ruby 3.4 no longer includes it
  gem 'capybara',                 '2.7.1'
end

group :development do
  gem 'puma',                     '~> 6.6'      # the server for `rails s`; Ruby 3 no longer includes WEBrick
  gem 'web-console',              '~> 4.2'
end

group :test do
  gem 'simplecov', '~> 0.22', require: false # started in spec/rails_helper.rb
  gem 'database_cleaner', '~> 2.1'
  gem 'shoulda-matchers', '~> 6.4'
  gem 'pdf-inspector', '~> 1.3', require: 'pdf/inspector' # reads the text of PDF responses
end

group :production do
  gem 'unicorn',                  '~> 4.9.0'
end
