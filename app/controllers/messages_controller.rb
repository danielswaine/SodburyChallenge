class MessagesController < ApplicationController
  skip_before_action :verify_authenticity_token
  before_action :require_valid_token

  PAYLOAD_FIELD_COUNT = 11

  def sms
    data = params[:Payload].to_s.split(' ')
    formatted_params = create_params_from_webhook_data(data)

    if formatted_params
      Message.create(message_params(formatted_params))
    else
      Rails.logger.warn("SMS webhook: ignored an unreadable payload (#{data.count} fields)")
    end

    head :ok
  end

  private

  def require_valid_token
    head :forbidden unless valid_token?
  end

  def valid_token?
    expected = ENV['TWILIO_APP_TOKEN'].to_s
    expected.present? && ActiveSupport::SecurityUtils.secure_compare(params[:token].to_s, expected)
  end

  def create_params_from_webhook_data(data)
    return unless data.count == PAYLOAD_FIELD_COUNT

    gps_fix_timestamp = parse_gps_fix_timestamp(data[1], data[2])
    return unless gps_fix_timestamp

    ActionController::Parameters.new(
      {
        message: {
          team_number: data[0],
          gps_fix_timestamp: gps_fix_timestamp,
          latitude: Message.convert_to_latitude(data[3], data[4]).to_s,
          longitude: Message.convert_to_longitude(data[5], data[6]).to_s,
          speed: Message.convert_to_kph(data[7]).to_s,
          battery_voltage: data[8],
          battery_level: data[9],
          rssi: data[10],
          mobile_number: params[:SimUniqueName]
        }
      }
    )
  end

  def parse_gps_fix_timestamp(date, time)
    return unless date =~ /\A\d{6}\z/ && time =~ /\A\d{6}/

    Message.format_date(date, time)
  rescue ArgumentError # e.g. month 13
    nil
  end

  def message_params(formatted)
    formatted.require(:message).permit(
      :team_number, :gps_fix_timestamp, :latitude, :longitude, :speed,
      :battery_voltage, :battery_level, :rssi, :mobile_number
    )
  end
end
