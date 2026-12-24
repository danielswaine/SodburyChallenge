source 'https://rubygems.org'

gem 'rails',                      '4.2.11.3'  # includes BigDecimal.new fix for Ruby 2.6
gem 'bcrypt',                     '3.1.12' #'3.1.7'
gem 'capistrano',                 '~> 3.4.0'
gem 'faker',                      '1.4.2'
gem 'will_paginate',              '~> 3.0.7'
gem 'bootstrap-will_paginate',    '~> 0.0.10'
gem 'bootstrap-sass',             '~> 3.4.1'   # 3.4 compiles with SassC; 3.2 needed Ruby Sass
gem 'sassc-rails',                '~> 2.1'     # Ruby Sass (sass-rails 5) is dead
gem 'uglifier',                   '2.5.3'
gem 'jquery-rails',               '4.0.3'
gem 'turbolinks',                 '2.3.0'
gem 'jbuilder',                   '2.2.3'
gem 'sdoc',                       '0.4.0', group: :doc
gem 'prawn_rails',                '~> 0.0.11'
gem 'prawn-table',                '~> 0.2.2'
gem 'bootstrap-datepicker-rails', '~> 1.4.0'
gem 'strong_password',            '~> 0.0.5'
gem 'twilio-ruby',                '~> 5.26.0'
gem 'pg',                         '~> 0.21.0'   # all environments: dev and test use Postgres too

# ffi 1.17+ requires ruby 3.0+; pin to 1.16.x for ruby 2.6 compatibility
gem 'ffi', '~> 1.16.0'

group :development, :test do
  gem 'byebug',                   '3.4.0'
  gem 'spring',                   '1.1.3'
  gem 'rspec-rails',              '~> 3.4'
  gem 'spring-commands-rspec',    '1.0.4'
  gem 'factory_bot_rails',        '~> 4.8.2'
  gem 'capybara',                 '2.7.1'
  gem 'coveralls', require: false
end

group :development do
  gem 'web-console',              '2.0.0.beta3'
end

group :test do
  gem 'database_cleaner'
  gem 'shoulda-matchers', '~> 3.1'
end

group :production do
  gem 'unicorn',                  '~> 4.9.0'
  gem 'rails_12factor',           '0.0.2'
end
