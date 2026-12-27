# Every example runs at the same moment, so specs that use today's date or the
# current time (current-year results, start times, lateness) give the same result
# whenever they run – no failures just after midnight or at New Year.
#
# A spec can still move the clock with `travel_to` or `travel` (see the TimeHelpers
# in spec_helper.rb), but without a block: Rails 5.1 raises if blocks are nested, and
# the clock is put back after each example anyway. To use the real clock, tag the example `real_time: true`.
RSpec.configure do |config|
  frozen_time = Time.utc(2026, 6, 13, 10, 0, 0) # a Saturday morning in June

  config.around(:each) do |example|
    if example.metadata[:real_time]
      example.run
    else
      travel_to(frozen_time) { example.run }
    end
  end
end
