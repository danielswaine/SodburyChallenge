require 'rails_helper'
require Rails.root.join('lib', 'middleware', 'kore_webhook')

# The middleware is only added in production (config/environments/production.rb),
# so it's tested here on its own, in front of a stand-in app. Requests are built
# the way Unicorn passes them on, including REQUEST_PATH.
RSpec.describe KoreWebhookAuthentication do
  let(:secret) { 'kore-secret' }
  let(:token) { 'test-token' }
  let(:host) { 'example.org' }
  let(:webhook_path) { "/receive/sms/#{token}" }
  let(:body) { 'Payload=1,2,3&SimUniqueName=sim-1' }

  let(:app) do
    lambda do |env|
      @app_called = true
      @app_body = env['rack.input'].read
      [200, { 'Content-Type' => 'text/plain' }, ['OK']]
    end
  end
  let(:middleware) { described_class.new(app, secret, '/receive/sms') }

  around do |example|
    keys = %w[TWILIO_APP_TOKEN KORE_WEBHOOK_SECRET]
    saved = keys.map { |key| [key, ENV[key]] }.to_h
    ENV['TWILIO_APP_TOKEN'] = token
    ENV['KORE_WEBHOOK_SECRET'] = secret
    begin
      example.run
    ensure
      saved.each { |key, value| value.nil? ? ENV.delete(key) : ENV[key] = value }
    end
  end

  def sign(body, secret: self.secret, scheme: 'https', host: self.host, path: webhook_path)
    Digest::SHA256.hexdigest("#{secret}POST#{scheme}://#{host}#{path}#{body}")
  end

  def request_env(path: webhook_path, body: self.body, signature: nil, forwarded_proto: 'https',
                  method: 'POST', scheme: 'https')
    env = Rack::MockRequest.env_for("#{scheme}://#{host}#{path}", method: method, input: body)
    env['REQUEST_PATH'] = path
    env['HTTP_HOST'] = host
    env['HTTP_X_FORWARDED_PROTO'] = forwarded_proto if forwarded_proto
    env['HTTP_KORE_SIGNATURE'] = signature if signature
    env
  end

  def call(env)
    status, _headers, response_body = middleware.call(env)
    [status, response_body.join]
  end

  describe '.needed_for?' do
    it 'returns true when not running a rake task (the app server)' do
      expect(described_class.needed_for?([])).to eq(true)
    end

    it 'returns true for other rake tasks' do
      expect(described_class.needed_for?(%w[db:migrate])).to eq(true)
    end

    it 'returns false for asset tasks' do
      expect(described_class.needed_for?(%w[assets:precompile])).to eq(false)
      expect(described_class.needed_for?(%w[assets:clobber])).to eq(false)
    end
  end

  describe '.new' do
    it 'refuses to start without a secret' do
      expect { described_class.new(app, nil, '/receive/sms') }
        .to raise_error(ArgumentError, /KORE_WEBHOOK_SECRET/)
      expect { described_class.new(app, '', '/receive/sms') }
        .to raise_error(ArgumentError, /KORE_WEBHOOK_SECRET/)
    end

    it 'refuses to start without TWILIO_APP_TOKEN' do
      ENV.delete('TWILIO_APP_TOKEN')
      expect { described_class.new(app, secret, '/receive/sms') }
        .to raise_error(KeyError, /TWILIO_APP_TOKEN/)
    end

    it 'refuses to start with an empty TWILIO_APP_TOKEN' do
      ENV['TWILIO_APP_TOKEN'] = ''
      expect { described_class.new(app, secret, '/receive/sms') }
        .to raise_error(KeyError, /TWILIO_APP_TOKEN/)
    end
  end

  describe 'requests to other paths' do
    it 'passes them to the app without checking a signature' do
      status, = call(request_env(path: '/challenges', method: 'GET'))
      expect(status).to eq(200)
      expect(@app_called).to eq(true)
    end

    it 'passes on paths that only start like the webhook' do
      status, = call(request_env(path: '/receive/smsother'))
      expect(status).to eq(200)
      expect(@app_called).to eq(true)
    end
  end

  describe 'webhook requests' do
    context 'with a valid signature' do
      it 'passes the request to the app' do
        status, response_body = call(request_env(signature: sign(body)))
        expect(status).to eq(200)
        expect(response_body).to eq('OK')
      end

      it 'leaves the body for the app to read' do
        call(request_env(signature: sign(body)))
        expect(@app_body).to eq(body)
      end
    end

    shared_examples 'an unauthorized request' do
      it 'responds 401 without calling the app' do
        status, headers, response_body = middleware.call(env)
        response_body = response_body.join
        expect(status).to eq(401)
        expect(headers['Content-Type']).to eq('text/plain')
        expect(response_body).to eq('Unauthorized')
        expect(@app_called).to be_nil
      end
    end

    context 'with the wrong signature' do
      let(:env) { request_env(signature: 'f' * 64) }
      it_behaves_like 'an unauthorized request'
    end

    context 'when the body was changed after signing' do
      let(:env) { request_env(signature: sign('Payload=9,9,9')) }
      it_behaves_like 'an unauthorized request'
    end

    # Rails routes these to the webhook too.
    ['/receive/sms/test-token/', '/receive/sms/test-token.json', '/receive//sms/test-token'].each do |path|
      context "without a signature, sent to #{path}" do
        let(:env) { request_env(path: path) }
        it_behaves_like 'an unauthorized request'
      end
    end

    context 'without a signature, for a different token' do
      let(:env) { request_env(path: '/receive/sms/another-token') }
      it_behaves_like 'an unauthorized request'
    end

    context 'when signed with a different secret' do
      let(:env) { request_env(signature: sign(body, secret: 'not-the-secret')) }
      it_behaves_like 'an unauthorized request'
    end

    context 'when signed for http but received over https' do
      let(:env) { request_env(signature: sign(body, scheme: 'http')) }
      it_behaves_like 'an unauthorized request'
    end

    context 'when signed for a different host' do
      let(:env) { request_env(signature: sign(body, host: 'evil.example.com')) }
      it_behaves_like 'an unauthorized request'
    end

    context 'without a signature' do
      it 'responds 401 without calling the app' do
        status, = call(request_env(signature: nil))
        expect(status).to eq(401)
        expect(@app_called).to be_nil
      end
    end

    context 'without an X-Forwarded-Proto header' do
      it "uses the request's own scheme" do
        status, = call(request_env(signature: sign(body), forwarded_proto: nil))
        expect(status).to eq(200)
      end
    end

    context 'when the proxy received https but passed it on over http' do
      it 'uses the X-Forwarded-Proto scheme' do
        status, = call(request_env(scheme: 'http', forwarded_proto: 'https', signature: sign(body)))
        expect(status).to eq(200)
      end
    end

    context "when the server doesn't set REQUEST_PATH" do
      it 'still checks the signature' do
        env = request_env(signature: 'f' * 64)
        env.delete('REQUEST_PATH')
        status, = call(env)
        expect(status).to eq(401)
        expect(@app_called).to be_nil
      end
    end

    it 'uses the secret it was given' do
      ENV['KORE_WEBHOOK_SECRET'] = 'some-other-secret'
      status, = call(request_env(signature: sign(body)))
      expect(status).to eq(200)
    end

    it 'does not print the secret or signatures' do
      signature = sign(body)
      expect { call(request_env(signature: signature)) }
        .not_to output(/#{secret}|#{signature}/).to_stdout
    end

    it 'does not print anything for other requests' do
      expect { call(request_env(path: '/challenges', method: 'GET')) }
        .not_to output.to_stdout
    end
  end
end
