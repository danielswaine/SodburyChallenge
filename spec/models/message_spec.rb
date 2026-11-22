require 'rails_helper'

RSpec.describe Message, type: :model do
  describe '.convert_to_latitude' do
    it 'converts N latitude properly' do
      expect(Message.convert_to_latitude('5123.456', 'N')).to eq(51.39093)
    end

    it 'converts S latitude and makes it negative' do
      expect(Message.convert_to_latitude('5123.456', 'S')).to eq(-51.39093)
    end
  end

  describe '.convert_to_longitude' do
    it 'converts E longitude properly' do
      expect(Message.convert_to_longitude('00123.456', 'E')).to eq(1.39093)
    end

    it 'converts W longitude and makes it negative' do
      expect(Message.convert_to_longitude('00123.456', 'W')).to eq(-1.39093)
    end
  end

  describe '.convert_to_kph' do
    it 'transforms knots to kilometres per hour' do
      expect(Message.convert_to_kph(10)).to eq(18.5)
    end
  end

  describe '.format_date' do
    it 'parses ddmmyy and hhmmss into UTC time' do
      date = '100321'        # 10 March 2021
      time = '123045'        # 12:30:45
      expect(Message.format_date(date, time)).to eq(Time.parse('20210310T123045Z'))
    end
  end

  describe '.battery_character_to_word' do
    it 'returns Good for G' do
      expect(Message.battery_character_to_word('G')).to eq('Good')
    end

    it 'returns Low for L' do
      expect(Message.battery_character_to_word('L')).to eq('Low')
    end

    it 'returns Dead for D' do
      expect(Message.battery_character_to_word('D')).to eq('Dead')
    end

    it 'returns Unknown for anything else' do
      expect(Message.battery_character_to_word('X')).to eq('Unknown')
    end
  end

  describe '.dbm_to_word' do
    it 'classifies >= -70 as Excellent' do
      expect(Message.dbm_to_word(-70)).to eq('Excellent')
      expect(Message.dbm_to_word(-30)).to eq('Excellent')
    end

    it 'classifies below -70 down to -85 as Good' do
      expect(Message.dbm_to_word(-80)).to eq('Good')
      expect(Message.dbm_to_word(-85)).to eq('Good')
      expect(Message.dbm_to_word(-70)).to eq('Excellent') # boundary handled above
    end

    it 'classifies below -85 down to -100 as Fair' do
      expect(Message.dbm_to_word(-90)).to eq('Fair')
      expect(Message.dbm_to_word(-100)).to eq('Fair')
    end

    it 'classifies below -100 as Poor' do
      expect(Message.dbm_to_word(-120)).to eq('Poor')
    end

    it 'classifies values between the whole-number boundaries' do
      expect(Message.dbm_to_word(-70.5)).to eq('Good')
      expect(Message.dbm_to_word(-85.5)).to eq('Fair')
      expect(Message.dbm_to_word(-100.5)).to eq('Poor')
    end

    it 'returns Unknown for nil or odd values' do
      expect(Message.dbm_to_word(nil)).to eq('Unknown')
      expect(Message.dbm_to_word('-80')).to eq('Unknown')
      expect(Message.dbm_to_word(Float::NAN)).to eq('Unknown')
    end
  end

  describe '.rssi_to_dbm' do
    it 'handles 0 as <= -113 dBm' do
      expect(Message.rssi_to_dbm(0)).to eq('<= -113 dBm')
    end

    it 'handles 1 as -111 dBm' do
      expect(Message.rssi_to_dbm(1)).to eq('-111 dBm')
    end

    it 'scales values between 2 and 30' do
      # linear scale of 2..30 onto -109..-53, whole dBm
      expect(Message.rssi_to_dbm(2)).to eq('-109 dBm')
      expect(Message.rssi_to_dbm(15)).to eq('-83 dBm')
      expect(Message.rssi_to_dbm(30)).to eq('-53 dBm')
    end

    it 'handles 31 as >= -51 dBm' do
      expect(Message.rssi_to_dbm(31)).to eq('>= -51 dBm')
    end

    it 'handles 99 as Not detectable' do
      expect(Message.rssi_to_dbm(99)).to eq('Not detectable')
    end

    it 'returns Unknown for out of range' do
      expect(Message.rssi_to_dbm(32)).to eq('Unknown')
      expect(Message.rssi_to_dbm(98)).to eq('Unknown')
      expect(Message.rssi_to_dbm(999)).to eq('Unknown')
    end
  end

  describe '.format_message' do
    let(:message) do
      Message.new(
        id: 1,
        team_number: 42,
        gps_fix_timestamp: Time.utc(2021, 1, 1, 0, 0, 0),
        latitude: '5123.456N',
        longitude: '00123.456E',
        battery_level: 'G',
        battery_voltage: '3.7',
        speed: '5',
        rssi: 10,
        mobile_number: '447700900000'
      )
    end

    it 'returns a hash with nicely formatted fields' do
      formatted = Message.format_message(message)
      expect(formatted[:id]).to eq(1)
      expect(formatted[:team_number]).to eq(42)
      expect(formatted[:timestamp]).to eq(message.gps_fix_timestamp)
      expect(formatted[:latitude]).to eq(message.latitude)
      expect(formatted[:longitude]).to eq(message.longitude)
      expect(formatted[:battery]).to include('Good')
      expect(formatted[:speed]).to eq('5')
      expect(formatted[:rssi]).to include('dBm')
      expect(formatted[:mobile_number]).to eq('447700900000')
    end

    it 'shows the battery level and voltage' do
      expect(Message.format_message(message)[:battery]).to eq('Good (3.7V)')
    end

    it 'shows only the battery level when there is no voltage' do
      message.battery_voltage = nil
      expect(Message.format_message(message)[:battery]).to eq('Good')
    end

    it 'shows just Unknown when there is no battery reading at all' do
      message.battery_level = nil
      message.battery_voltage = ''
      expect(Message.format_message(message)[:battery]).to eq('Unknown')
    end

    it 'reports Unknown signal when rssi is missing' do
      message.rssi = nil
      expect(Message.format_message(message)[:rssi]).to eq('Unknown')
    end

    it 'reports Not detectable when the modem reports 99' do
      message.rssi = 99
      expect(Message.format_message(message)[:rssi]).to eq('Not detectable')
    end

    it 'classifies the edge values correctly' do
      message.rssi = 0
      expect(Message.format_message(message)[:rssi]).to eq('<= -113 dBm (Poor)')
      message.rssi = 31
      expect(Message.format_message(message)[:rssi]).to eq('>= -51 dBm (Excellent)')
    end
  end

  describe '.find_messages_from_challenge_date' do
    before do
      Message.destroy_all
      # create one team messages around date
      @date = Time.zone.parse('2021-03-10')
      # older than a week should be excluded
      Message.create!(team_number: 1, gps_fix_timestamp: @date - 8.days)
      # within window
      @msg1 = Message.create!(team_number: 1, gps_fix_timestamp: @date - 1.day)
      @msg2 = Message.create!(team_number: 1, gps_fix_timestamp: @date + 2.days)
      # another team
      @msg3 = Message.create!(team_number: 2, gps_fix_timestamp: @date)
    end

    it 'groups messages by team and returns latest plus route' do
      result = Message.find_messages_from_challenge_date(@date)
      expect(result.map { |h| h[:team_number] }.sort).to eq([1, 2])
      team1 = result.detect { |h| h[:team_number] == 1 }
      expect(team1[:latest][:id]).to eq(@msg2.id)
      # route should be sorted descending by timestamp
      expect(team1[:route].map { |r| r[:id] }).to eq([@msg2.id, @msg1.id])
    end
  end
end
