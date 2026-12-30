require 'digest'

# Checks the signature on KORE SMS webhooks (POST <path>/<TWILIO_APP_TOKEN>)
# before they reach the app. KORE signs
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

    @app = app
    @secret = webhook_secret
    @path = "#{path}/#{ENV.fetch('TWILIO_APP_TOKEN')}"
  end

  def call(env)
    request = Rack::Request.new(env)
    return @app.call(env) unless request.path == @path

    if Rack::Utils.secure_compare(expected_signature(request), env['HTTP_KORE_SIGNATURE'].to_s)
      @app.call(env)
    else
      [401, { 'Content-Type' => 'text/plain' }, ['Unauthorized']]
    end
  end

  private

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
