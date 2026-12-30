ENV['RAILS_ENV'] ||= 'test'

# Test Coverage Report (report found in coverage/index.html)
require 'simplecov'
SimpleCov.start 'rails' do
  enable_coverage :branch # also check that both sides of each `if` are tested
end

require File.expand_path('../../config/environment', __FILE__)

# The specs empty the database they run against, so refuse to run in any other
# environment (e.g. through the `web` service, which is development).
unless Rails.env.test?
  abort("Specs must run with RAILS_ENV=test (got #{Rails.env}). Use `docker compose run --rm test`.")
end

# Don't add additional requires here. Put them in dedicated files in
# `spec/support` instead.
require 'spec_helper'
require 'rspec/rails'

# Load `.rb` files from `spec/support' and its subdirectories.
Dir[Rails.root.join('spec/support/**/*.rb')].each { |f| require f }

# Apply pending migrations before the tests are run.
ActiveRecord::Migration.maintain_test_schema!

RSpec.configure do |config|
  # Automatically mix in different behaviours to tests based on their file
  # location. For example, enable calls to `get` and `post` in specs under
  # `spec/controllers`; the alternative is to explicitly tag specs with their
  # type. See <https://relishapp.com/rspec/rspec-rails/docs> for a list of the
  # available types.
  config.infer_spec_type_from_file_location!

  # Filter lines from Rails gems in backtraces. Arbitrary gems may also be
  # filtered via: `config.filter_gems_from_backtrace("gem name")`.
  config.filter_rails_from_backtrace!

  # Include the Capybara matchers on request specs
  config.include Capybara::RSpecMatchers, type: :request
end
