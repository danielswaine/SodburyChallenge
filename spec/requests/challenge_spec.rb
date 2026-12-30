require 'rails_helper'

RSpec.describe Challenge, type: :request do
  let(:user) { create(:user) }
  let(:challenge) { create(:challenge) }

  let(:login_message) { 'Please log in to manage challenges.' }

  context 'when logged out' do
    describe 'index' do
      subject { get challenges_path }
      it_behaves_like 'a page requiring login'
    end

    describe 'show' do
      context 'when requested as HTML' do
        subject { get challenge_path(challenge, format: :html) }
        it_behaves_like 'a page requiring login'
      end

      context 'when requested as a PDF' do
        subject { get challenge_path(challenge, format: :pdf) }
        it_behaves_like 'a page requiring login'
      end
    end

    describe 'clipper' do
      subject { get clipper_path(challenge) }
      it_behaves_like 'a page requiring login'
    end

    describe 'master_list' do
      subject { get master_list_path(challenge) }
      it_behaves_like 'a page requiring login'
    end

    describe 'team_certificates' do
      subject { get team_certificates_path(challenge) }
      it_behaves_like 'a page requiring login'
    end

    describe 'statistics' do
      subject { get statistics_path(challenge) }
      it_behaves_like 'a page requiring login'
    end

    describe 'map_update' do
      subject { get map_update_path(challenge) }
      it_behaves_like 'a page requiring login'

      it 'responds 401 to background (XHR) requests instead of redirecting' do
        get map_update_path(challenge), xhr: true
        expect(response).to have_http_status(:unauthorized)
      end
    end

    describe 'map' do
      subject { get map_path(challenge) }
      it_behaves_like 'a page requiring login'
    end

    describe 'publish (PATCH)' do
      subject { patch publish_path(challenge) }
      it_behaves_like 'a page requiring login'

      it 'does not publish the challenge' do
        subject
        expect(challenge.reload.published).to be false
      end
    end

    describe 'publish (PUT)' do
      subject { put publish_path(challenge) }
      it_behaves_like 'a page requiring login'
    end

    describe 'new' do
      subject { get new_challenge_path }
      it_behaves_like 'a page requiring login'
    end

    describe 'create' do
      subject { post challenges_path, params: { challenge: { date: Date.today, time_allowed: 5 } } }
      it_behaves_like 'a page requiring login'

      it 'does not create a challenge' do
        expect { subject }.not_to change(Challenge, :count)
      end
    end

    describe 'update' do
      subject { patch challenge_path(challenge), params: { challenge: { time_allowed: 8 } } }
      it_behaves_like 'a page requiring login'

      it 'does not update the challenge' do
        expect { subject }.not_to change { challenge.reload.time_allowed }
      end
    end

    describe 'destroy' do
      subject { delete challenge_path(challenge) }
      it_behaves_like 'a page requiring login'

      it 'does not destroy the challenge' do
        challenge
        expect { subject }.not_to change(Challenge, :count)
      end
    end
  end

  context 'when logged in' do
    before { sign_in user }

    describe 'index' do
      it 'orders by date then time allowed' do
        five_yesterday  = create(:challenge, date: Date.yesterday)
        eight_yesterday = create(:challenge, :eight_hour, date: Date.yesterday)
        five_today      = create(:challenge, date: Date.today)
        eight_today     = create(:challenge, :eight_hour, date: Date.today)

        get challenges_path
        rows = rendered_page.all('tbody tr').map { |row| row.all('td')[0..1].map { |td| td.text.strip } }
        expect(rows).to eq(
          [five_today, eight_today, five_yesterday, eight_yesterday].map do |c|
            [c.date.strftime('%-d %B %Y'), "#{c.time_allowed} hours"]
          end
        )
      end
    end

    describe 'show' do
      it "lists the challenge's goals by checkpoint number" do
        g1 = create(:goal, challenge: challenge)
        g2 = create(:goal, challenge: challenge)
        create(:goal) # another challenge's
        get challenge_path(challenge)
        numbers = rendered_page.all('tbody tr').map { |row| row.all('td')[0].text.strip }
        expect(numbers).to eq([g1, g2].map { |g| g.checkpoint.number.to_s })
      end

      context 'when requested as HTML' do
        it 'renders page' do
          get challenge_path(challenge)
          expect(response.body).to include(
            "#{challenge.time_allowed} Hour Challenge #{challenge.date.year}"
          )
        end
      end

      context 'when requested as a PDF' do
        context 'when there are no checkpoints to display' do
          it 'redirects to the challenge saying no checkpoints have been added' do
            get challenge_path(challenge, format: :pdf)
            expect_redirect_with_flash(challenge_path(challenge), danger: 'No checkpoints added.')
          end
        end

        context 'when there are checkpoints to display' do
          it 'downloads pdf' do
            create(:goal, challenge: challenge)
            get challenge_path(challenge, format: :pdf)
            expect(response).to be_pdf
          end

          it 'lists the start, then compulsory, then other checkpoints, each by number' do
            checkpoint = ->(number) { create(:checkpoint, number: number, grid_reference: "1000-00#{number}") }
            [30, 10].each { |number| create(:goal, challenge: challenge, checkpoint: checkpoint[number]) }
            [25, 20].each { |number| create(:goal, :compulsory, challenge: challenge, checkpoint: checkpoint[number]) }
            create(:goal, :start_point, challenge: challenge, checkpoint: checkpoint[40])
            get challenge_path(challenge, format: :pdf)
            expect(pdf_text.grep(/\A1000-/)).to eq(%w[1000-0040 1000-0020 1000-0025 1000-0010 1000-0030])
          end

          it "shows the title, each checkpoint's details and the finish" do
            checkpoint = create(:checkpoint, number: 20, grid_reference: '1000-0020')
            create(:goal, :compulsory, challenge: challenge, checkpoint: checkpoint, points_value: 50)
            get challenge_path(challenge, format: :pdf)
            expect(pdf_text.first).to eq("Sodbury Challenge #{challenge.date.year} - 5 Hour")
            expect(pdf_text.join('|')).to include('Compulsory|20|1000-0020|50|Finish (Scout Hut)|-|7275-8265|-')
          end

          it 'explains each bonus, leaving the start out of the number of checkpoints' do
            challenge.update!(bonus_one: '{ visit: 2, value: 15 }', bonus_three: '{ visit: [4, 5, 6], value: 20 }')
            create(:goal, :start_point, challenge: challenge)
            create_list(:goal, 3, challenge: challenge)
            get challenge_path(challenge, format: :pdf)
            expect(pdf_text.grep(/\ABonus \d/)).to eq(
              [
                'Bonus 1 - visiting 2 out of 3 checkpoints = 15 points',
                'Bonus 3 - visiting checkpoints 4, 5 and 6 = 20 points'
              ]
            )
          end

          it 'puts the points calculation on its own page for 8 hours only' do
            eight_hour = create(:challenge, :eight_hour)
            [challenge, eight_hour].each { |c| create(:goal, challenge: c) }

            get challenge_path(challenge, format: :pdf)
            expect(pdf_pages.size).to eq(1)

            get challenge_path(eight_hour, format: :pdf)
            expect(pdf_pages.size).to eq(2)
            expect(pdf_pages.last.first).to eq('Points Calculation')
          end
        end
      end

      context 'when the challenge does not exist' do
        # Rails turns RecordNotFound into a 404 page in production
        it 'raises RecordNotFound' do
          expect { get challenge_path(0) }.to raise_error(ActiveRecord::RecordNotFound)
        end
      end
    end

    describe 'clipper' do
      it 'downloads pdf' do
        create(:goal, challenge: challenge)
        get clipper_path(challenge, format: :pdf)
        expect(response).to be_pdf
      end

      it 'lists the checkpoints by number, without the start' do
        [30, 10, 20].each do |number|
          create(:goal, challenge: challenge, checkpoint: create(:checkpoint, number: number))
        end
        create(:goal, :start_point, challenge: challenge, checkpoint: create(:checkpoint, number: 5))
        get clipper_path(challenge, format: :pdf)

        # The page has several copies of the clipper, one under another.
        numbers = pdf_pages.first.grep(/\A\d+\z/)
        expect(numbers.first(3)).to eq(%w[10 20 30])
        expect(numbers).not_to include('5')
      end

      it "has spaces for the team's details on the second page" do
        create(:goal, challenge: challenge)
        get clipper_path(challenge, format: :pdf)
        expect(pdf_pages.size).to eq(2)
        expect(pdf_pages.last.first(6)).to eq(
          ['Team Number:', 'Team Name:', 'Start Time:', 'Due Phone In Time:', 'Due Finish Time:', 'Actual Finish Time:']
        )
      end

      context 'with no goals or start points' do
        it 'redirects to the challenge saying no checkpoints have been added' do
          get clipper_path(challenge, format: :pdf)
          expect_redirect_with_flash(challenge_path(challenge), danger: 'No checkpoints added.')
        end
      end

      context 'with only start points' do
        it 'redirects to the challenge saying no checkpoints have been added' do
          create(:goal, :start_point, challenge: challenge)
          get clipper_path(challenge, format: :pdf)
          expect_redirect_with_flash(challenge_path(challenge), danger: 'No checkpoints added.')
        end
      end

      # Rails turns UnknownFormat into a 406 page in production
      it 'rejects html' do
        create(:goal, challenge: challenge)
        expect { get clipper_path(challenge) }
          .to raise_error(ActionController::UnknownFormat)
      end
    end

    describe 'master_list' do
      context 'when there are no checkpoints to display' do
        it 'redirects to the challenge saying no checkpoints have been added' do
          get master_list_path(challenge, date: challenge.date, format: :pdf)
          expect_redirect_with_flash(challenge_path(challenge), danger: 'No checkpoints added.')
        end
      end

      context 'when there are checkpoints to display' do
        it 'downloads pdf' do
          create(:goal, challenge: challenge)
          get master_list_path(challenge, date: challenge.date, format: :pdf)
          expect(response).to be_pdf
        end

        it "shows each checkpoint once, with both challenges' points" do
          eight_hour = create(:challenge, :eight_hour, date: challenge.date)
          checkpoint = create(:checkpoint, number: 20, grid_reference: '1000-0020', description: 'Old stile')
          create(:goal, challenge: challenge, checkpoint: checkpoint, points_value: 10)
          create(:goal, :compulsory, challenge: eight_hour, checkpoint: checkpoint, points_value: 50)
          get master_list_path(challenge, date: challenge.date, format: :pdf)
          # Joined, as the points can wrap onto a second line.
          expect(pdf_text.join(' ').squish).to end_with(
            'Description 20 5hr (10), 8hr Comp (50) 1000-0020 Old stile'
          )
        end
      end

      context 'without a date' do
        it 'redirects to the challenge saying no checkpoints have been added' do
          create(:goal, challenge: challenge)
          get master_list_path(challenge, format: :pdf)
          expect_redirect_with_flash(challenge_path(challenge), danger: 'No checkpoints added.')
        end
      end

      # Rails turns UnknownFormat into a 406 page in production
      it 'rejects html' do
        create(:goal, challenge: challenge)
        expect { get master_list_path(challenge, date: challenge.date) }
          .to raise_error(ActionController::UnknownFormat)
      end
    end

    describe 'team_certificates' do
      it 'makes a certificate for each team on that date' do
        five_today = create(:challenge, date: Date.today)
        eight_today = create(:challenge, :eight_hour, date: Date.today)
        yesterday = create(:challenge, date: Date.yesterday)
        create(:team, challenge: five_today, name: 'Five Hour Team')
        create(:team, challenge: eight_today, name: 'Eight Hour Team')
        create(:team, challenge: yesterday, name: 'Yesterday Team')
        get team_certificates_path(five_today, date: Date.today, format: :pdf)
        expect(pdf_text).to include('Five Hour Team', 'Eight Hour Team')
        expect(pdf_text).not_to include('Yesterday Team')
      end

      it 'puts the 5 hour teams first, each challenge in start time order' do
        eight_hour = create(:challenge, :eight_hour, date: challenge.date)
        create(:team, challenge: eight_hour, name: 'Team D', planned_start_time: '18:30')
        create(:team, challenge: eight_hour, name: 'Team C', planned_start_time: '18:00')
        create(:team, challenge: challenge, name: 'Team B', planned_start_time: '19:30')
        create(:team, challenge: challenge, name: 'Team A', planned_start_time: '19:00')
        get team_certificates_path(challenge, date: challenge.date, format: :pdf)
        expect(pdf_text.grep(/\ATeam /)).to eq(['Team A', 'Team B', 'Team C', 'Team D'])
      end

      it 'downloads pdf' do
        create(:team, challenge: challenge)
        get team_certificates_path(challenge, date: challenge.date, format: :pdf)
        expect(response).to be_pdf
      end

      context 'when there are no teams to display' do
        it 'redirects to the challenge saying no teams have been added' do
          get team_certificates_path(challenge, date: challenge.date, format: :pdf)
          expect_redirect_with_flash(challenge_path(challenge), danger: 'No teams added.')
        end
      end

      context 'without a date' do
        it 'redirects to the challenge saying no teams have been added' do
          create(:team, challenge: challenge)
          get team_certificates_path(challenge, format: :pdf)
          expect_redirect_with_flash(challenge_path(challenge), danger: 'No teams added.')
        end
      end

      # Rails turns UnknownFormat into a 406 page in production
      it 'rejects html' do
        create(:team, challenge: challenge)
        expect { get team_certificates_path(challenge, date: challenge.date) }
          .to raise_error(ActionController::UnknownFormat)
      end
    end

    describe 'new' do
      it 'shows the new challenge form' do
        get new_challenge_path
        expect(response).to show_page('New Challenge')
        expect(rendered_page).to have_css('form#new_challenge')
      end
    end

    describe 'create' do
      context 'with invalid information' do
        it 'does not create a challenge' do
          post challenges_path, params: { challenge: { date: '' } }
          expect(Challenge.count).to eq(0)
          expect(response).to show_page('New Challenge')
        end

        ['', '0', '-1', '1.5', 'five', '6', '12'].each do |hours|
          it "does not create a challenge with time allowed #{hours.inspect}" do
            post challenges_path, params: { challenge: { date: Date.today, time_allowed: hours } }
            expect(Challenge.count).to eq(0)
            expect(response).to show_page('New Challenge')
            expect(response.body).to have_css('#error_explanation li', text: 'Time allowed')
          end
        end
      end

      context 'with valid information' do
        it 'creates a challenge' do
          post challenges_path, params: { challenge: {
            date: Date.today,
            time_allowed: 5
          } }
          expect(Challenge.count).to eq(1)
          expect(Challenge.last).to have_attributes(date: Date.today, time_allowed: 5)
          expect_redirect_with_flash(challenges_path, success: 'Challenge created successfully.')
          expect(response.body).to include('Manage Challenges')
        end
      end
    end

    describe 'destroy' do
      let!(:challenge) { create(:challenge) }

      it 'destroys challenge' do
        delete challenge_path(challenge)
        expect(Challenge.count).to eq(0)
        expect_redirect_with_flash(challenges_path, success: 'Challenge deleted.')
      end

      it 'destroys its goals' do
        create_list(:goal, 2, challenge: challenge)
        expect { delete challenge_path(challenge) }.to change(Goal, :count).from(2).to(0)
      end
    end

    describe 'update' do
      let(:bonus) { '{ visit: 22, value: 15 }' }

      def update_bonus(value)
        patch challenge_path(challenge), params: { challenge: { bonus_one: value } }
      end

      context 'with invalid bonus' do
        before { update_bonus('invalid') }

        it 're-renders the form for that challenge' do
          expect(rendered_page).to have_css("form[action='#{challenge_path(challenge)}']")
        end

        it 'does not update challenge' do
          expect(response).to show_page("#{challenge.time_allowed} Hour Challenge #{challenge.date.year}")
          expect(rendered_page).to have_css('.alert-danger', text: 'Bonus one does not have a valid format')
          expect(challenge.reload.bonus_one).not_to eq('invalid')
        end

        it 'only shows the error once' do
          get challenges_path
          expect(response.body).not_to include('Bonus one does not have a valid format')
        end
      end

      context 'with two invalid bonuses' do
        it 'shows what is wrong with each one' do
          patch challenge_path(challenge), params: { challenge: { bonus_one: 'invalid', bonus_three: '{ VISIT }' } }
          expect(rendered_page).to have_css(
            '.alert-danger',
            text: 'Bonus one does not have a valid format and Bonus three contains invalid characters'
          )
        end
      end

      context 'with valid bonus' do
        it 'updates challenge' do
          update_bonus(bonus)
          expect_redirect_with_flash(challenges_path, success: 'Challenge updated.')
          expect(response.body).to include('Manage Challenges')
        end

        it 'saves the bonus in a tidy format' do
          update_bonus('{visit:22,value:15}')
          expect(challenge.reload.bonus_one).to eq(bonus)
        end
      end
    end

    describe 'publish' do
      context 'when scoring incomplete' do
        it 'does not publish' do
          create(:team, challenge: challenge, score: 10)
          create(:team, challenge: challenge)
          patch publish_path(challenge)
          expect(challenge.reload.published).to be false
          expect_redirect_with_flash(
            teams_path,
            danger: 'Please score all teams in the challenge before publishing results.'
          )
        end
      end

      context 'when scoring complete' do
        context 'with valid challenge' do
          it 'publishes results' do
            create_list(:team, 2, challenge: challenge, score: 10)
            patch publish_path(challenge)
            expect(challenge.reload.published).to be true
            expect_redirect_with_flash(results_path, success: 'Results published successfully.')
          end
        end

        context 'when already published' do
          # Publishing again is harmless and simply succeeds
          it 'stays published' do
            published = create(:challenge, :published)
            create(:team, challenge: published, score: 10)
            patch publish_path(published)
            expect(published.reload.published).to be true
            expect_redirect_with_flash(results_path, success: 'Results published successfully.')
          end
        end

        context 'with invalid challenge' do
          # Publishing re-runs validations, so a challenge holding a bad
          # bonus (e.g. saved before the validation existed) can't publish.
          # NB: the challenges page still has to read it, so the bad value
          # must look like a bonus (visit must be >= 1).
          before do
            challenge.update_column(:bonus_one, '{ visit: 0, value: 5 }')
            create_list(:team, 2, challenge: challenge, score: 10)
            patch publish_path(challenge)
          end

          it 'does not publish results' do
            expect(challenge.reload.published).to be false
          end

          it 'redirects to challenges with an error' do
            expect_redirect_with_flash(challenges_path, danger: 'Results could not be published.')
          end
        end
      end
    end

    describe 'statistics' do
      it "shows the challenge's statistics page" do
        get statistics_path(challenge)
        expect(response).to show_page("#{challenge.time_allowed} Hour Challenge #{challenge.date.year} - Statistics")
      end

      it 'lists the checkpoints and their visits by number' do
        [30, 10, 20].each do |number|
          create(:goal, challenge: challenge, checkpoint: create(:checkpoint, number: number))
        end
        create(:team, challenge: challenge, visited: '10, 20')
        create(:team, challenge: challenge, visited: '20')
        get statistics_path(challenge)
        chart_js = response.body.gsub(/\s+/, '')
        expect(chart_js).to include('categories:[10,20,30,]')
        expect(chart_js).to include('data:[[1],[2],[0],]')
      end

      context 'when no team has visited a checkpoint' do
        before do
          create(:goal, challenge: challenge)
          create(:team, challenge: challenge)
          get statistics_path(challenge)
        end

        it 'says so instead of drawing the chart' do
          expect(response.body).to include('No checkpoints have been visited yet!')
          expect(response.body).not_to have_css('#checkpoints-visited')
        end
      end

      context 'when teams have visited checkpoints' do
        let(:checkpoints) { create_list(:checkpoint, 3) }
        let(:numbers) { checkpoints.map(&:number) }
        # The chart data is rendered into inline JS; strip whitespace so the
        # assertions don't depend on the template's indentation.
        let(:chart_js) { response.body.gsub(/\s+/, '') }

        before do
          checkpoints.each { |cp| create(:goal, challenge: challenge, checkpoint: cp) }
          first, second, = numbers
          create(:team, challenge: challenge, visited: "#{first}, #{second}")
          create(:team, challenge: challenge, visited: first.to_s)
          # Visits from another challenge must not be counted
          other = create(:challenge)
          checkpoints.each { |cp| create(:goal, challenge: other, checkpoint: cp) }
          create(:team, challenge: other, visited: numbers.join(', '))

          get statistics_path(challenge)
        end

        it 'draws the chart' do
          expect(response.body).to have_css('#checkpoints-visited')
        end

        it "lists each of the challenge's checkpoints" do
          expect(chart_js).to include("categories:[#{numbers.join(',')},]")
        end

        it 'counts visits per checkpoint for this challenge only' do
          expect(chart_js).to include('data:[[2],[1],[0],]')
        end
      end
    end

    describe 'map_update' do
      let(:date) { Date.new(2025, 6, 14) }
      let(:challenge) { create(:challenge, date: date) }
      let(:json) { JSON.parse(response.body) }

      def get_map_update(for_challenge = challenge)
        get map_update_path(for_challenge)
      end

      it 'renders json' do
        get_map_update
        expect(response.media_type).to eq('application/json')
      end

      it 'returns empty goals and locations when there is no data' do
        get_map_update
        expect(json).to eq('goals' => [], 'locations' => [])
      end

      describe 'goals' do
        it 'includes checkpoint details and scoring for each goal' do
          goal = create(:goal, :compulsory, challenge: challenge, points_value: 50)
          get_map_update

          expect(json['goals']).to eq(
            [
              {
                'number' => goal.checkpoint.number,
                'grid_reference' => goal.checkpoint.grid_reference,
                'description' => goal.checkpoint.description,
                'points_value' => [
                  {
                    'time_allowed' => challenge.time_allowed,
                    'points_value' => 50,
                    'start' => false,
                    'compulsory' => true
                  }
                ]
              }
            ]
          )
        end

        context 'with challenges on the same and other dates' do
          let!(:eight_hour) { create(:challenge, :eight_hour, date: date) }
          let(:shared) { create(:checkpoint) }

          before do
            create(:goal, challenge: challenge, checkpoint: shared, points_value: 10)
            create(:goal, challenge: eight_hour, checkpoint: shared, points_value: 20)
            create(:goal, challenge: create(:challenge, date: date - 1.day))
          end

          it 'only includes checkpoints from challenges on the same date' do
            get_map_update
            expect(json['goals'].map { |g| g['number'] }).to eq([shared.number])
          end

          it 'combines the scoring from each challenge for a shared checkpoint' do
            get_map_update
            scoring = json['goals'].first['points_value'].map do |p|
              [p['time_allowed'], p['points_value']]
            end
            expect(scoring).to contain_exactly([5, 10], [8, 20])
          end

          it 'returns the same data whichever challenge on that date is requested' do
            get_map_update(challenge)
            five_hour_json = json
            get_map_update(eight_hour)
            expect(JSON.parse(response.body)).to eq(five_hour_json)
          end
        end
      end

      describe 'locations' do
        let(:noon) { date.in_time_zone.change(hour: 12) }

        def message_at(team_number, time)
          Message.create!(
            team_number: team_number, gps_fix_timestamp: time,
            latitude: '51.59', longitude: '-2.39', rssi: 20
          )
        end

        let!(:too_old) { message_at(7, noon - 8.days) }
        let!(:earlier) { message_at(7, noon - 1.hour) }
        let!(:latest)  { message_at(7, noon) }
        let!(:other)   { message_at(9, noon) }

        before { get_map_update }

        let(:team7) { json['locations'].find { |l| l['team_number'] == 7 } }

        it 'returns one entry per team' do
          expect(json['locations'].map { |l| l['team_number'] }).to contain_exactly(7, 9)
        end

        it "returns each team's latest position" do
          expect(team7['latest']['id']).to eq(latest.id)
        end

        it 'returns the route newest first, ignoring messages over a week old' do
          expect(team7['route'].map { |r| r['id'] }).to eq([latest.id, earlier.id])
        end
      end
    end

    describe 'map' do
      before do
        allow(ENV).to receive(:[]).and_call_original
        allow(ENV).to receive(:[]).with('GOOGLE_MAPS_APIKEY').and_return('test-maps-key')
        get map_path(challenge)
      end

      it "shows the challenge's tracking page" do
        expect(response).to show_page("Team Tracking #{challenge.date.year}")
      end

      it 'renders the tracking page' do
        expect(response).to have_http_status(:ok)
        expect(response.body).to include("Team Tracking #{challenge.date.year}")
      end

      it 'loads the Google Maps API with the configured key' do
        expect(response.body).to include(
          'maps.googleapis.com/maps/api/js?key=test-maps-key'
        )
      end

      it 'renders the map container with a map id' do
        expect(response.body).to have_css('#map[data-map-id]')
      end

      it 'renders a hidden, empty box for location errors' do
        expect(rendered_page).to have_css('#location-error.hidden', text: /\A\z/)
      end

      it 'renders an empty team locations table for the JavaScript to fill' do
        expect(response.body).to have_css('table#team-locations tbody')
        expect(response.body).not_to have_css('table#team-locations tbody tr')
      end
    end
  end
end
