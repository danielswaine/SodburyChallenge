require 'rails_helper'

RSpec.describe 'Messages SMS webhook', type: :request do
  let(:token) { 'test-token-123' }
  let(:valid_parts) do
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

    post "/receive/sms/#{token}", params: params_hash
  end

  describe 'POST receive/sms/:token' do
    context 'with valid token and 11-part payload' do
      let(:parts) { valid_parts }

      it 'creates a Message and returns success' do
        # spy on create to see parameters
        expect(Message).to receive(:create).and_call_original

        expect { post_sms(parts) }.to change(Message, :count).by(1)

        expect(response).to have_http_status(:ok)

        message = Message.order(:id).last
        expect(message.team_number.to_s).to eq '13'
        expect(message.mobile_number).to eq '447700900000'
        expect(message.gps_fix_timestamp).to eq Time.utc(2020, 10, 4, 12, 34, 56)
        expect(message.latitude).to be_present
        expect(message.longitude).to be_present
        expect(message.speed).to be_present
      end
    end

    context 'with valid token but wrong payload length' do
      let(:short_parts) { ['13', '041020', '123456'] }

      it 'does not create a Message' do
        expect { post_sms(short_parts) }.not_to change(Message, :count)
        expect(response).to have_http_status(:ok)
      end

      it 'does not create a Message when there are too many parts' do
        expect { post_sms(valid_parts + ['extra']) }.not_to change(Message, :count)
        expect(response).to have_http_status(:ok)
      end
    end

    context 'with valid token but no payload' do
      it 'does not create a Message' do
        expect { post "/receive/sms/#{token}", params: { SimUniqueName: '447700900000' } }
          .not_to change(Message, :count)
        expect(response).to have_http_status(:ok)
      end
    end

    context 'with valid token but an unreadable GPS date or time' do
      it 'does not create a Message when the date is out of range' do
        parts = valid_parts.dup
        parts[1] = '991399' # month 13

        expect { post_sms(parts) }.not_to change(Message, :count)
        expect(response).to have_http_status(:ok)
      end

      it 'does not create a Message when the date is not digits' do
        parts = valid_parts.dup
        parts[1] = 'abcdef'

        expect { post_sms(parts) }.not_to change(Message, :count)
        expect(response).to have_http_status(:ok)
      end

      it 'does not create a Message when the time is not digits' do
        parts = valid_parts.dup
        parts[2] = 'abcdef'

        expect { post_sms(parts) }.not_to change(Message, :count)
        expect(response).to have_http_status(:ok)
      end
    end

    context 'with invalid token' do
      it 'is rejected with 403 and creates nothing' do
        expect { post '/receive/sms/wrong-token', params: { Payload: valid_parts.join(' ') } }
          .not_to change(Message, :count)
        expect(response).to have_http_status(:forbidden)
      end
    end

    context 'when TWILIO_APP_TOKEN is not set' do
      it 'rejects every token' do
        ENV.delete('TWILIO_APP_TOKEN')

        expect { post_sms(valid_parts) }.not_to change(Message, :count)
        expect(response).to have_http_status(:forbidden)
      end
    end

    context 'with CSRF protection on, as in production' do
      around do |example|
        original = ActionController::Base.allow_forgery_protection
        ActionController::Base.allow_forgery_protection = true
        example.run
      ensure
        ActionController::Base.allow_forgery_protection = original
      end

      it 'accepts a valid token without a CSRF token' do
        expect { post_sms(valid_parts) }.to change(Message, :count).by(1)
        expect(response).to have_http_status(:ok)
      end
    end
  end
end
