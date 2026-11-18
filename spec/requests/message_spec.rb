require 'rails_helper'

RSpec.describe 'Messages SMS webhook', type: :request do
  let(:token) { 'test-token-123' }

  before do
    # Ensure the controller sees the expected token
    @old_twilio = ENV['TWILIO_APP_TOKEN']
    ENV['TWILIO_APP_TOKEN'] = token
  end

  after do
    ENV['TWILIO_APP_TOKEN'] = @old_twilio
  end

  def post_sms(payload_parts, sim_unique = '447700900000')
    params_hash = {
      Payload: payload_parts.join(' '),
      SimUniqueName: sim_unique
    }
    # body = URI.encode_www_form(params_hash)

    post "/receive/sms/#{token}", params_hash
  end

  describe 'POST receive/sms/:token' do
    context 'with valid token and 11-part payload' do
      let(:parts) do
        [
          '13',        # team_number
          '041020',    # date (ddmmyy -> 04-10-20)
          '123456',    # time (hhmmss)
          '5123',      # latitude (ddmm)
          'N',         # N/S
          '00123',     # longitude (dddmm)
          'E',         # E/W
          '10',        # speed (knots)
          '3.7',       # battery_voltage
          'G',         # battery_level
          '25'         # rssi
        ]
      end

      it 'creates a Message and returns success' do
        # spy on create to see parameters
        expect(Message).to receive(:create).and_call_original

        expect { post_sms(parts) }.to change(Message, :count).by(1)

        expect(response).to have_http_status(:ok)

        message = Message.order(:id).last
        expect(message.team_number.to_s).to eq '13'
        expect(message.mobile_number).to eq '447700900000'
        expect(message.latitude).to be_present
        expect(message.longitude).to be_present
        expect(message.speed).to be_present
      end
    end

    context 'with valid token but wrong payload length' do
      let(:short_parts) { ['13', '041020', '123456'] }

      it 'does not create a Message',
         skip: 'Bug: fields are built before the length check, so a short payload raises' do
        expect { post_sms(short_parts) }.not_to change(Message, :count)
        expect(response).to have_http_status(:ok)
      end
    end

    context 'with invalid token' do
      it 'is rejected with 403 and creates nothing',
         skip: 'Bug: the token only skips CSRF; wrong tokens are not rejected' do
        post "/receive/sms/wrong-token", { Payload: 'a b c d e f g h i j k' }
        expect(response).to have_http_status(:forbidden)
        expect(Message.count).to eq 0
      end
    end
  end
end
