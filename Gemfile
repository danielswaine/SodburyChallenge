source 'https://rubygems.org'

gem 'rails',                      '~> 6.1.7'
# Pins so `bundle update rails` doesn't pull in versions this app isn't ready for:
gem 'sprockets',                  '~> 3.7'    # Sprockets 4 needs app/assets/config/manifest.js
gem 'nokogiri',                   '~> 1.13.10' # 1.14+ needs Ruby 2.7
gem 'bcrypt',                     '3.1.12' #'3.1.7'
gem 'capistrano',                 '~> 3.4.0'
gem 'faker',                      '~> 2.22.0'
gem 'will_paginate',              '~> 3.1'
gem 'bootstrap-will_paginate',    '~> 0.0.10'
gem 'bootstrap-sass',             '~> 3.4.1'   # 3.4 compiles with SassC; 3.2 needed Ruby Sass
gem 'sassc-rails',                '~> 2.1'     # Ruby Sass (sass-rails 5) is dead
gem 'uglifier',                   '2.5.3'
gem 'jquery-rails',               '~> 4.3'
gem 'turbolinks',                 '~> 2.5.3'  # last Turbolinks Classic
gem 'sdoc',                       '0.4.0', group: :doc
gem 'prawn_rails',                '~> 0.0.11'
gem 'prawn-table',                '~> 0.2.2'
gem 'bootstrap-datepicker-rails', '~> 1.4.0'
gem 'strong_password',            '~> 0.0.5'
gem 'twilio-ruby',                '~> 5.26.0'
gem 'pg',                         '~> 1.5.9'    # all environments: dev and test use Postgres too (1.6 needs Ruby 2.7)

# ffi 1.17+ requires ruby 3.0+; pin to 1.16.x for ruby 2.6 compatibility
gem 'ffi', '~> 1.16.0'

group :development, :test do
  gem 'byebug',                   '3.4.0'
  gem 'spring',                   '~> 2.0'
  gem 'rspec-rails',              '~> 4.1'
  gem 'spring-commands-rspec',    '1.0.4'
  gem 'factory_bot_rails',        '~> 4.8.2'
  gem 'capybara',                 '2.7.1'
  gem 'coveralls', require: false
end

group :development do
  gem 'web-console',              '~> 4.0'
end

group :test do
  gem 'database_cleaner'
  gem 'shoulda-matchers', '~> 4.5'
  gem 'pdf-inspector', '~> 1.3', require: 'pdf/inspector' # reads the text of PDF responses
end

group :production do
  gem 'unicorn',                  '~> 4.9.0'
end
