Rails.application.config.generators do |g|
  g.factory_bot suffix: 'factory'
  g.fixture_replacement :factory_bot
end
