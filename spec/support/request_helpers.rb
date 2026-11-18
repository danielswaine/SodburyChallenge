# Helpers for request specs
module RequestHelpers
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

RSpec.configure do |config|
  config.include RequestHelpers, type: :request
end
