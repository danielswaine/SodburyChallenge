require 'openssl'

class KoreWebhookAuthentication
  def initialize(app, webhook_secret, path)
    @app = app
    @secret = webhook_secret
    @path = path + "/" + ENV["TWILIO_APP_TOKEN"]
  end

  def call(env)
    request = Rack::Request.new(env)
    puts request.inspect

    if request.env["REQUEST_PATH"] == @path
      puts "KORE Webhook incoming..."

      body = request.body.read
      request.body.rewind

      validate_token = ENV["KORE_WEBHOOK_SECRET"] + "POST" + request.env["HTTP_X_FORWARDED_PROTO"] + "://" + request.env["HTTP_HOST"] + request.env["REQUEST_PATH"] + body
      expected_signature = Digest::SHA256.hexdigest(validate_token)

      puts "ValidateToken = " + validate_token.to_s
      puts "ExpectedSignature = " + expected_signature.to_s
      puts "KoreSignature = " + request.env["HTTP_KORE_SIGNATURE"].to_s

      if Rack::Utils.secure_compare(expected_signature, request.env["HTTP_KORE_SIGNATURE"])
        puts "KORE Webhook Signature Success!"
        @app.call(env)
      else
        puts "KORE Webhook Unauthorized!"
        return [401, { 'Content-Type' => 'application/json' }, ['Unauthorized']]
      end
    else
      @app.call(env)
    end
  end
end
