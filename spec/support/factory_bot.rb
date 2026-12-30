# `factory_bot` is a flexible replacement for test fixtures.
# See <https://github.com/thoughtbot/factory_bot_rails>.
RSpec.configure do |config|
  config.include FactoryBot::Syntax::Methods

  config.before(:suite) do
    begin
      DatabaseCleaner.start
      FactoryBot.lint
    ensure
      DatabaseCleaner.clean
    end
  end
end
