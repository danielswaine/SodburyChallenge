# Capybara's matchers (have_css, have_selector) and Capybara.string are used to
# check rendered pages in request specs. There are no browser (feature) specs.
require 'capybara/rails'
require 'capybara/rspec'

# Ignore extra spaces and line breaks when checking a page's text.
Capybara.default_normalize_ws = true
