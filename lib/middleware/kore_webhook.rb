require 'digest'

# Checks the signature on KORE SMS webhooks (POST <path>/<TWILIO_APP_TOKEN>)
# before they reach the app. Everything under <path> is checked, because Rails
# also routes variations such as <path>/<token>/ and <path>/<token>.json to the
# webhook. The app checks the token itself. KORE signs
#   SHA256(secret + "POST" + url + body)
# and sends the hex digest in the Kore-Signature header. Other requests are
# passed straight through.
class KoreWebhookAuthentication
  # Rake tasks that boot the app but never serve a request, so they don't need
  # the webhook secret (e.g. `assets:precompile` while building or deploying).
  def self.needed_for?(rake_tasks)
    rake_tasks.none? { |task| task.start_with?('assets:') }
  end

  def initialize(app, webhook_secret, path)
    if webhook_secret.to_s.empty?
      raise ArgumentError, 'KORE webhook secret is missing (set KORE_WEBHOOK_SECRET)'
    end

    if ENV['TWILIO_APP_TOKEN'].to_s.empty?
      raise KeyError, 'SMS webhook token is missing (set TWILIO_APP_TOKEN)'
    end

    @app = app
    @secret = webhook_secret
    @path = path
  end

  def call(env)
    request = Rack::Request.new(env)
    return @app.call(env) unless webhook?(request)

    if Rack::Utils.secure_compare(expected_signature(request), env['HTTP_KORE_SIGNATURE'].to_s)
      @app.call(env)
    else
      [401, { 'Content-Type' => 'text/plain' }, ['Unauthorized']]
    end
  end

  private

  # Rails ignores repeated slashes when routing, so ignore them here too.
  def webhook?(request)
    request.path.squeeze('/').start_with?("#{@path}/")
  end

  def expected_signature(request)
    body = request.body.read
    request.body.rewind

    # request.scheme honours X-Forwarded-Proto from the proxy, and falls back
    # to the request's own scheme without it.
    host = request.env['HTTP_HOST'] || request.host_with_port
    url = "#{request.scheme}://#{host}#{request.path}"
    Digest::SHA256.hexdigest("#{@secret}POST#{url}#{body}")
  end
end
