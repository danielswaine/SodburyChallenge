require 'openssl'

class KoreWebhookAuthentication
  def initialize(app, webhook_secret, path)
    @app = app
    @secret = webhook_secret
    @path = path + "/" + ENV["TWILIO_APP_TOKEN"]
  end

  def call(env)
    request = Rack::Request.new(env)

    if request.env["REQUEST_PATH"] == @path
      body = request.body.read
      request.body.rewind

      validate_token = ENV["KORE_WEBHOOK_SECRET"] + "POST" + request.env["HTTP_X_FORWARDED_PROTO"] + "://" + request.env["HTTP_HOST"] + request.env["REQUEST_PATH"] + body
      expected_signature = Digest::SHA256.hexdigest(validate_token)

      if Rack::Utils.secure_compare(expected_signature, request.env["HTTP_KORE_SIGNATURE"])
        @app.call(env)
      else
        return [401, { 'Content-Type' => 'application/json' }, ['Unauthorized']]
      end
    else
      @app.call(env)
    end
  end
end
