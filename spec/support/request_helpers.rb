# Helpers for request specs.
module RequestHelpers
  # Logs a user in through the login form.
  def sign_in(user)
    post login_path, params: { session: { email: user.email, password: user.password } }
  end

  # The response body as a Capybara node, to check what the page shows, e.g.
  #   expect(rendered_page).to have_css('form#new_team')
  def rendered_page
    Capybara.string(response.body)
  end

  # The text of a PDF response, one string per line of text.
  def pdf_text
    PDF::Inspector::Text.analyze(response.body).strings
  end

  # The text of a PDF response page by page, e.g. pdf_pages.last for the last page.
  def pdf_pages
    PDF::Inspector::Page.analyze(response.body).pages.map { |page| page[:strings] }
  end

  # Asserts the response redirects to +path+, follows the redirect and checks
  # the flash, e.g.
  #   expect_redirect_with_flash(challenges_path, success: 'Challenge deleted.')
  def expect_redirect_with_flash(path, flash_messages)
    expect(response).to redirect_to path
    follow_redirect!
    flash_messages.each do |type, message|
      expect(flash[type]).to eq(message)
    end
  end
end

# For a logged-out request in `subject`. The including spec sets the expected
# message with `let(:login_message) { 'Please log in to manage teams.' }`.
RSpec.shared_examples 'a page requiring login' do
  it 'redirects to the login page with a message' do
    subject
    expect_redirect_with_flash(login_path, danger: login_message)
  end
end

# expect(response).to show_page('New Team') – a successful HTML page whose
# <title> starts with that page title.
RSpec::Matchers.define :show_page do |title|
  def page_title(response)
    (Nokogiri::HTML(response.body).at('title')&.text).to_s
  end

  match do |response|
    response.status == 200 && page_title(response).start_with?("#{title} - ")
  end

  failure_message do |response|
    "expected the #{title.inspect} page, got status #{response.status} with title #{page_title(response).inspect}"
  end
end

# expect(response).to be_pdf – served as a PDF, and the body really is one.
RSpec::Matchers.define :be_pdf do
  match do |response|
    response.media_type == 'application/pdf' && response.body.start_with?('%PDF')
  end

  failure_message do |response|
    "expected a PDF, got #{response.media_type} starting #{response.body[0, 20].inspect}"
  end
end

RSpec.configure do |config|
  config.include RequestHelpers, type: :request
end
