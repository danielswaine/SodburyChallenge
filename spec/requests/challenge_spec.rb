require 'rails_helper'

RSpec.describe Challenge, type: :request do
  let(:user) { create(:user) }
  let(:challenge) { create(:challenge) }

  shared_examples 'a page requiring login' do
    it 'redirects to the login page with a message' do
      subject
      expect(response).to redirect_to login_path
      follow_redirect!
      expect(flash[:danger]).to be_present
      expect(response.body).to include('Please log in to manage challenges.')
    end
  end

  describe 'non-logged in user' do
    describe 'get index' do
      subject { get challenges_path }
      it_behaves_like 'a page requiring login'
    end

    describe 'get show' do
      context 'html' do
        subject { get challenge_path(challenge), format: :html }
        it_behaves_like 'a page requiring login'
      end

      context 'pdf' do
        subject { get challenge_path(challenge), format: :pdf }
        it_behaves_like 'a page requiring login'
      end
    end

    describe 'get clipper' do
      subject { get clipper_path(challenge) }
      it_behaves_like 'a page requiring login'
    end

    describe 'get master list' do
      subject { get master_list_path(challenge) }
      it_behaves_like 'a page requiring login'
    end

    describe 'get team certificates' do
      subject { get team_certificates_path(challenge) }
      it_behaves_like 'a page requiring login'
    end

    describe 'get statistics' do
      subject { get statistics_path(challenge) }
      it_behaves_like 'a page requiring login'
    end

    describe 'get map update' do
      subject { get map_update_path(challenge) }
      it_behaves_like 'a page requiring login'
    end

    describe 'get map' do
      subject { get map_path(challenge) }
      it_behaves_like 'a page requiring login'
    end

    describe 'patch publish' do
      subject { patch publish_path(challenge) }
      it_behaves_like 'a page requiring login'

      it 'should not publish the challenge' do
        subject
        expect(challenge.reload.published).to be false
      end
    end

    describe 'put publish' do
      subject { put publish_path(challenge) }
      it_behaves_like 'a page requiring login'
    end

    describe 'get new' do
      subject { get new_challenge_path }
      it_behaves_like 'a page requiring login'
    end

    describe 'submitting to create action' do
      subject { post challenges_path, challenge: { date: Date.today, time_allowed: 5 } }
      it_behaves_like 'a page requiring login'

      it 'should not create a challenge' do
        expect { subject }.not_to change(Challenge, :count)
      end
    end

    describe 'submitting to update action' do
      subject { patch challenge_path(challenge), challenge: { time_allowed: 8 } }
      it_behaves_like 'a page requiring login'

      it 'should not update the challenge' do
        expect { subject }.not_to change { challenge.reload.time_allowed }
      end
    end

    describe 'submitting to destroy action' do
      subject { delete challenge_path(challenge) }
      it_behaves_like 'a page requiring login'

      it 'should not destroy the challenge' do
        challenge
        expect { subject }.not_to change(Challenge, :count)
      end
    end
  end

  describe 'logged in' do
    before { sign_in user }

    describe 'index' do
      it 'should order by date then time allowed' do
        ch  = create(:challenge, date: Date.yesterday)
        ch2 = create(:challenge, :eight_hour, date: Date.yesterday)
        ch3 = create(:challenge, date: Date.today)
        ch4 = create(:challenge, :eight_hour, date: Date.today)

        get challenges_path
        expect(assigns(:challenges).to_a).to eq [ch3, ch4, ch, ch2]
      end
    end

    describe 'show' do
      it 'assigns @goals' do
        g1 = create(:goal, challenge: challenge)
        g2 = create(:goal, challenge: challenge)
        get challenge_path(challenge)
        expect(assigns(:goals).to_a).to eq [g1, g2]
      end

      context 'html' do
        it 'should render page' do
          get challenge_path(challenge)
          expect(response.body).to include(
            "#{challenge.time_allowed} Hour Challenge #{challenge.date.year}"
          )
        end
      end

      context 'pdf' do
        context 'when no checkpoints to display' do
          it 'should redirect to the challenge saying no checkpoints have been added',
             skip: 'Bug: downloads a team sheet with no checkpoints instead' do
            get challenge_path(challenge), format: :pdf
            expect(response).to redirect_to challenge_path(challenge)
            follow_redirect!
            expect(flash[:danger]).to eq('No checkpoints added.')
          end
        end

        context 'when checkpoints to display' do
          it 'should download pdf' do
            create(:goal, challenge: challenge)
            get challenge_path(challenge), format: :pdf
            expect(response.content_type).to eq('application/pdf')
          end
        end
      end

      context 'when the challenge does not exist' do
        # Rails turns RecordNotFound into a 404 page in production
        it 'should raise RecordNotFound' do
          expect { get challenge_path(0) }.to raise_error(ActiveRecord::RecordNotFound)
        end
      end
    end

    describe 'clipper' do
      it 'assigns @challenge' do
        get clipper_path(challenge), format: :pdf
        expect(assigns(:challenge)).to eq(challenge)
      end

      it 'should download pdf' do
        create(:goal, challenge: challenge)
        get clipper_path(challenge), format: :pdf
        expect(response.content_type).to eq('application/pdf')
      end

      context 'with no goals or start points' do
        it 'should redirect to the challenge saying no checkpoints have been added',
           skip: 'Bug: downloads an empty clipper sheet instead' do
          get clipper_path(challenge), format: :pdf
          expect(response).to redirect_to challenge_path(challenge)
          follow_redirect!
          expect(flash[:danger]).to eq('No checkpoints added.')
        end
      end

      context 'with only start points' do
        it 'should download pdf' do
          create(:goal, :start_point, challenge: challenge)
          get clipper_path(challenge), format: :pdf
          expect(response.content_type).to eq('application/pdf')
        end
      end

      it 'should respond 406 Not Acceptable to html',
         skip: 'Bug: only a PDF template exists, so HTML raises MissingTemplate (500)' do
        get clipper_path(challenge)
        expect(response).to have_http_status(:not_acceptable)
      end
    end

    describe 'master_list' do
      it 'assigns @goals' do
        date = Date.today
        ch = create(:challenge, date: date - 1.day)
        create(:goal, challenge: ch)
        ch1 = create(:challenge, date: date)
        ch1_g1 = create(:goal, challenge: ch1)
        ch2 = create(:challenge, date: date)
        ch2_g1 = create(:goal, challenge: ch2)
        ch2_g2 = create(:goal, challenge: ch2, checkpoint_id: ch1_g1.checkpoint_id)

        get master_list_path(ch1, date: date), format: :pdf
        expect(assigns(:goals)).to eq(
          [
            [ch1_g1.checkpoint_id, [ch1_g1, ch2_g2]],
            [ch2_g1.checkpoint_id, [ch2_g1]]
          ]
        )
      end

      context 'when no checkpoints to display' do
        it 'should redirect to the challenge saying no checkpoints have been added',
           skip: 'Bug: downloads a PDF with an empty table instead' do
          get master_list_path(challenge, date: challenge.date), format: :pdf
          expect(response).to redirect_to challenge_path(challenge)
          follow_redirect!
          expect(flash[:danger]).to eq('No checkpoints added.')
        end
      end

      context 'when checkpoints to display' do
        it 'should download pdf' do
          create(:goal, challenge: challenge)
          get master_list_path(challenge, date: challenge.date), format: :pdf
          expect(response.content_type).to eq('application/pdf')
        end
      end

      context 'without a date' do
        it 'should redirect to the challenge saying no checkpoints have been added',
           skip: 'Bug: master_list.pdf.prawn calls Date.parse(nil) and raises' do
          create(:goal, challenge: challenge)
          get master_list_path(challenge), format: :pdf
          expect(response).to redirect_to challenge_path(challenge)
          follow_redirect!
          expect(flash[:danger]).to eq('No checkpoints added.')
        end
      end
    end

    describe 'team_certificates' do
      it 'assigns @challenges' do
        ch1 = create(:challenge, date: Date.today)
        ch2 = create(:challenge, date: Date.today)
        create(:challenge, date: Date.yesterday)
        get team_certificates_path(challenge, date: Date.today), format: :pdf
        expect(assigns(:challenges).to_a).to eq([ch1, ch2])
      end

      it 'should download pdf' do
        create(:team, challenge: challenge)
        get team_certificates_path(challenge, date: challenge.date), format: :pdf
        expect(response.content_type).to eq('application/pdf')
      end

      context 'when no teams to display' do
        it 'should redirect to the challenge saying no teams have been added',
           skip: 'Bug: downloads blank certificates instead' do
          get team_certificates_path(challenge, date: challenge.date), format: :pdf
          expect(response).to redirect_to challenge_path(challenge)
          follow_redirect!
          expect(flash[:danger]).to eq('No teams added.')
        end
      end

      context 'without a date' do
        it 'should redirect to the challenge saying no teams have been added',
           skip: 'Bug: downloads blank certificates instead' do
          create(:team, challenge: challenge)
          get team_certificates_path(challenge), format: :pdf
          expect(response).to redirect_to challenge_path(challenge)
          follow_redirect!
          expect(flash[:danger]).to eq('No teams added.')
        end
      end
    end

    describe 'new' do
      it 'should assign new challenge' do
        get new_challenge_path
        expect(assigns(:challenge)).to be_a_new(Challenge)
      end
    end

    describe 'create' do
      context 'with invalid information' do
        it 'should not create a challenge' do
          post challenges_path, { challenge: { date: '' } }
          expect(Challenge.count).to eq(0)
          expect(response).to render_template(:new)
        end

        ['', '0', '-1', '1.5', 'five'].each do |hours|
          it "should not create a challenge with time allowed #{hours.inspect}" do
            post challenges_path, { challenge: { date: Date.today, time_allowed: hours } }
            expect(Challenge.count).to eq(0)
            expect(response).to render_template(:new)
            expect(response.body).to have_css('#error_explanation li', text: 'Time allowed')
          end
        end
      end

      context 'with valid information' do
        it 'should create a challenge' do
          post challenges_path, { challenge: {
            date: Date.today,
            time_allowed: 5
          } }
          expect(Challenge.count).to eq(1)
          expect(Challenge.last).to have_attributes(date: Date.today, time_allowed: 5)
          expect(response).to redirect_to challenges_path
          follow_redirect!
          expect(flash[:success]).to be_present
          expect(response.body).to include('Challenge created successfully.')
          expect(response.body).to include('Manage Challenges')
        end
      end
    end

    describe 'destroy' do
      let!(:challenge) { create(:challenge) }

      it 'should destroy challenge' do
        delete challenge_path(challenge)
        expect(Challenge.count).to eq(0)
        expect(response).to redirect_to challenges_path
        follow_redirect!
        expect(flash[:success]).to be_present
        expect(response.body).to include('Challenge deleted.')
      end
    end

    describe 'update' do
      let(:bonus) { '{ visit: 22, value: 15 }' }

      context 'with invalid bonus' do
        it 'assigns @challenge' do
          patch challenge_path(challenge), { challenge: { bonus_one: 'invalid' } }
          expect(assigns(:challenge)).to eq(challenge)
        end

        it 'should not update challenge' do
          patch challenge_path(challenge), { challenge: { bonus_one: 'invalid' } }
          expect(response).to render_template(:show)
          expect(flash[:danger]).to be_present
          expect(response.body).to include('Bonus is incorrectly formatted.')
          expect(challenge.reload.bonus_one).not_to eq('invalid')
        end
      end

      context 'with valid bonus' do
        it 'assigns @challenge' do
          patch challenge_path(challenge), {
            challenge: { bonus_one: bonus }
          }
          expect(assigns(:challenge)).to eq(challenge)
        end

        it 'should update challenge' do
          patch challenge_path(challenge), {
            challenge: { bonus_one: bonus }
          }
          expect(Challenge.count).to eq(1)
          expect(response).to redirect_to challenges_path
          follow_redirect!
          expect(flash[:success]).to be_present
          expect(response.body).to include('Challenge updated.')
          expect(response.body).to include('Manage Challenges')
        end

        it 'should save the bonus in a tidy format' do
          patch challenge_path(challenge), {
            challenge: { bonus_one: '{visit:22,value:15}' }
          }
          expect(challenge.reload.bonus_one).to eq(bonus)
        end
      end
    end

    describe 'publish' do
      context 'when scoring incomplete' do
        it 'should not publish' do
          create(:team, challenge: challenge, score: 10)
          create(:team, challenge: challenge)
          patch publish_path(challenge)
          expect(challenge.reload.published).to be false
          expect(response).to redirect_to teams_path
          follow_redirect!
          expect(flash[:danger]).to be_present
          expect(response.body).to include(
            'Please score all teams in the challenge before publishing results.'
          )
        end
      end

      context 'when scoring complete' do
        context 'with valid challenge' do
          it 'should publish results' do
            create_list(:team, 2, challenge: challenge, score: 10)
            patch publish_path(challenge)
            expect(challenge.reload.published).to be true
            expect(response).to redirect_to results_path
            follow_redirect!
            expect(flash[:success]).to be_present
            expect(response.body).to include('Results published successfully.')
          end
        end

        context 'when already published' do
          # Publishing again is harmless and simply succeeds
          it 'should stay published' do
            published = create(:challenge, :published)
            create(:team, challenge: published, score: 10)
            patch publish_path(published)
            expect(published.reload.published).to be true
            expect(response).to redirect_to results_path
          end
        end

        context 'with invalid challenge' do
          # Publishing re-runs validations, so a challenge holding a bad
          # bonus (e.g. saved before the validation existed) can't publish.
          # NB: bonuses are eval'd when the challenges page renders, so the
          # bad value must still be harmless Ruby (visit must be >= 1).
          before do
            challenge.update_column(:bonus_one, '{ visit: 0, value: 5 }')
            create_list(:team, 2, challenge: challenge, score: 10)
            patch publish_path(challenge)
          end

          it 'should not publish results' do
            expect(challenge.reload.published).to be false
          end

          it 'should redirect to challenges with an error' do
            expect(response).to redirect_to challenges_path
            follow_redirect!
            expect(flash[:danger]).to be_present
            expect(response.body).to include('Results could not be published.')
          end
        end
      end
    end

    describe 'statistics' do
      it 'assigns @challenge' do
        get statistics_path(challenge)
        expect(assigns(:challenge)).to eq(challenge)
      end

      context 'when no team has visited a checkpoint' do
        before do
          create(:goal, challenge: challenge)
          create(:team, challenge: challenge)
          get statistics_path(challenge)
        end

        it 'should say so instead of drawing the chart' do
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
          create(:team, challenge: create(:challenge), visited: numbers.join(', '))

          get statistics_path(challenge)
        end

        it 'should draw the chart' do
          expect(response.body).to have_css('#checkpoints-visited')
        end

        it "should list each of the challenge's checkpoints" do
          expect(chart_js).to include("categories:[#{numbers.join(',')},]")
        end

        it 'should count visits per checkpoint for this challenge only' do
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

      it 'should render json' do
        get_map_update
        expect(response.content_type).to eq('application/json')
      end

      it 'should return empty goals and locations when there is no data' do
        get_map_update
        expect(json).to eq('goals' => [], 'locations' => [])
      end

      describe 'goals' do
        it 'should include checkpoint details and scoring for each goal' do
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

          it 'should only include checkpoints from challenges on the same date' do
            get_map_update
            expect(json['goals'].map { |g| g['number'] }).to eq([shared.number])
          end

          it 'should combine the scoring from each challenge for a shared checkpoint' do
            get_map_update
            scoring = json['goals'].first['points_value'].map do |p|
              [p['time_allowed'], p['points_value']]
            end
            expect(scoring).to contain_exactly([5, 10], [8, 20])
          end

          it 'should return the same data whichever challenge on that date is requested' do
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

        it 'should return one entry per team' do
          expect(json['locations'].map { |l| l['team_number'] }).to contain_exactly(7, 9)
        end

        it "should return each team's latest position" do
          expect(team7['latest']['id']).to eq(latest.id)
        end

        it 'should return the route newest first, ignoring messages over a week old' do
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

      it 'assigns @challenge' do
        expect(assigns(:challenge)).to eq(challenge)
      end

      it 'should render the tracking page' do
        expect(response).to have_http_status(:ok)
        expect(response.body).to include("Team Tracking #{challenge.date.year}")
      end

      it 'should load the Google Maps API with the configured key' do
        expect(response.body).to include(
          'maps.googleapis.com/maps/api/js?key=test-maps-key'
        )
      end

      it 'should render the map container with a map id' do
        expect(response.body).to have_css('#map[data-map-id]')
      end

      it 'should render an empty team locations table for the JavaScript to fill' do
        expect(response.body).to have_css('table#team-locations tbody')
        expect(response.body).not_to have_css('table#team-locations tbody tr')
      end
    end
  end
end
