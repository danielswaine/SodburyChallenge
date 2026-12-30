require 'rails_helper'

RSpec.describe Team, type: :request do
  let(:user) { create(:user) }
  let(:challenge) { create(:challenge) }
  let(:team) { create(:team) }

  context 'when logged out' do
    let(:login_message) { 'Please log in to manage teams.' }

    describe 'index' do
      subject { get teams_path }
      it_behaves_like 'a page requiring login'
    end

    describe 'public_times' do
      subject { get public_times_path }
      it_behaves_like 'a page requiring login'
    end

    describe 'new' do
      subject { get new_team_path }
      it_behaves_like 'a page requiring login'
    end

    describe 'edit' do
      subject { get edit_team_path(team) }
      it_behaves_like 'a page requiring login'
    end

    describe 'log' do
      subject { get log_team_path(team) }
      it_behaves_like 'a page requiring login'
    end

    describe 'update_times' do
      subject { patch log_team_path(team) }
      it_behaves_like 'a page requiring login'
    end

    describe 'score' do
      subject { get score_team_path(team) }
      it_behaves_like 'a page requiring login'
    end

    describe 'update_score' do
      subject { patch score_team_path(team) }
      it_behaves_like 'a page requiring login'
    end

    describe 'create' do
      subject { post teams_path }
      it_behaves_like 'a page requiring login'
    end

    describe 'update' do
      subject { patch team_path(team) }
      it_behaves_like 'a page requiring login'
    end

    describe 'destroy' do
      subject { delete team_path(team) }
      it_behaves_like 'a page requiring login'
    end
  end

  context 'when logged in' do
    before { sign_in user }

    describe 'index' do
      context 'when requested as HTML' do
        it 'lists every challenge, newest first' do
          create(:challenge, date: Date.new(2025, 6, 14))
          create(:challenge, :eight_hour, date: Date.new(2026, 6, 13))
          get teams_path(format: :html)
          headings = rendered_page.all('.panel-title').map { |h| h.text.strip }
          expect(headings).to eq(['8 Hour - 13 June 2026', '5 Hour - 14 June 2025'])
        end

        it 'lists the 5 hour challenge before the 8 hour one on the same date' do
          create(:challenge, :eight_hour, date: Date.new(2026, 6, 13))
          create(:challenge, date: Date.new(2026, 6, 13))
          get teams_path(format: :html)
          headings = rendered_page.all('.panel-title').map { |h| h.text.strip }
          expect(headings).to eq(['5 Hour - 13 June 2026', '8 Hour - 13 June 2026'])
        end
      end

      context 'when requested as a PDF' do
        it 'downloads pdf' do
          create(:team, challenge: challenge)
          get teams_path(date: challenge.date, format: :pdf)
          expect(response).to be_pdf
        end

        it 'lists the teams by start time, with their phone in and finish times' do
          create(:team, challenge: challenge, name: 'Late Team', planned_start_time: '18:30')
          create(:team, challenge: challenge, name: 'Early Team', planned_start_time: '18:00')
          get teams_path(date: challenge.date, format: :pdf)
          expect(pdf_text.last(10)).to eq(
            ['1', 'Early Team', '18:00', '20:30', '23:00',
             '2', 'Late Team', '18:30', '21:00', '23:30']
          )
        end

        context 'when there are no teams on that date' do
          it 'redirects to teams saying no teams have been added' do
            get teams_path(date: challenge.date, format: :pdf)
            expect_redirect_with_flash(teams_path, danger: 'No teams added.')
          end
        end
      end
    end

    describe 'public_times' do
      it 'downloads pdf' do
        create(:team, challenge: challenge)
        get public_times_path(date: challenge.date, format: :pdf)
        expect(response).to be_pdf
      end

      it 'allows an extra 30 minutes for each finish, and leaves out the phone in times' do
        create(:team, challenge: challenge, name: 'Late Team', planned_start_time: '18:30')
        create(:team, challenge: challenge, name: 'Early Team', planned_start_time: '18:00')
        get public_times_path(date: challenge.date, format: :pdf)
        expect(pdf_text.last(8)).to eq(
          ['1', 'Early Team', '18:00', '23:30',
           '2', 'Late Team', '18:30', '00:00']
        )
      end

      context 'when there are no teams on that date' do
        it 'redirects to teams saying no teams have been added' do
          get public_times_path(date: challenge.date, format: :pdf)
          expect_redirect_with_flash(teams_path, danger: 'No teams added.')
        end
      end

      # Rails turns UnknownFormat into a 406 page in production
      it 'rejects html' do
        create(:team, challenge: challenge)
        expect { get public_times_path(date: challenge.date) }
          .to raise_error(ActionController::UnknownFormat)
      end
    end

    describe 'log' do
      it do
        get log_team_path(team)
        expect(response.body).to include('Log Actual Times')
      end
    end

    describe 'update_times' do
      context 'with invalid information' do
        it 'does not update times' do
          patch log_team_path(team), params: { team: { actual_start_time: '12:' } }
          expect(response).to show_page('Log Actual Times')
          expect(team.actual_start_time).to eq(nil)
        end
      end

      context 'with valid information' do
        it 'updates times' do
          patch log_team_path(team), params: { team: { actual_start_time: '18:05' } }
          expect_redirect_with_flash(root_path, success: 'Team times saved.')
        end
      end

      context 'when a time is removed from a scored team' do
        it 'warns that the team has no score' do
          team.update!(visited: '0', actual_start_time: '18:00', phone_in_time: '20:30', finish_time: '23:00')
          patch log_team_path(team), params: { team: { finish_time: '' } }
          expect_redirect_with_flash(
            root_path,
            warning: "#{team.name} has no score until its start, phone in and finish times are complete."
          )
        end
      end
    end

    describe 'score' do
      context 'when all information is completed' do
        it 'allows team to be scored' do
          team.update(
            actual_start_time: '18:00',
            phone_in_time: '20:00',
            finish_time: '23:00'
          )
          get score_team_path(team)
          expect(response.body).to include('Score Team')
        end
      end

      context 'when actual start time has not been entered' do
        it 'does not allow team to be scored' do
          get score_team_path(team)
          expect_redirect_with_flash(
            log_team_path(team),
            danger: 'Please submit team start time before scoring.'
          )
        end
      end

      context 'when phone in time has not been entered' do
        it 'does not allow team to be scored' do
          team.update(actual_start_time: '18:00')
          get score_team_path(team)
          expect_redirect_with_flash(
            log_team_path(team),
            danger: 'Please submit phone in time (or mark as forgotten) before scoring.'
          )
        end
      end

      context 'when the team forgot to phone in' do
        it 'allows team to be scored' do
          team.update(
            actual_start_time: '18:00',
            forgot_to_phone_in: true,
            finish_time: '23:00'
          )
          get score_team_path(team)
          expect(response.body).to include('Score Team')
        end
      end

      context 'when finish time has not been entered' do
        it 'does not allow team to be scored' do
          team.update(actual_start_time: '18:00', phone_in_time: '20:30')
          get score_team_path(team)
          expect_redirect_with_flash(
            log_team_path(team),
            danger: 'Please submit finish time (or mark as dropped out) before scoring.'
          )
        end
      end

      context 'when the team dropped out' do
        it 'allows team to be scored' do
          team.update(
            actual_start_time: '18:00',
            phone_in_time: '20:30',
            dropped_out: true
          )
          get score_team_path(team)
          expect(response.body).to include('Score Team')
        end
      end
    end

    describe 'update_score' do
      let(:visited) do
        create_list(:goal, 3, challenge: team.challenge).map { |goal| goal.checkpoint.number }.join(', ')
      end

      context 'when the scorer disqualifies the team' do
        it 'saves the team as disqualified' do
          team.update!(actual_start_time: '18:00', phone_in_time: '20:30', finish_time: '23:00')
          patch score_team_path(team), params: { team: { visited: visited, manually_disqualified: 'true' } }
          expect(team.reload.disqualified).to eq(true)
        end
      end

      context 'with valid information' do
        it 'allows team to be scored' do
          team.update(
            actual_start_time: '18:00',
            phone_in_time: '20:00',
            finish_time: '23:00'
          )
          patch score_team_path(team), params: { team: { visited: visited } }
          expect_redirect_with_flash(teams_path, success: 'Team score saved.')
        end
      end

      context 'without any checkpoints' do
        it 'warns that the team still needs scoring' do
          team.update!(actual_start_time: '18:00', phone_in_time: '20:30', finish_time: '23:00')
          patch score_team_path(team), params: { team: { visited: '' } }
          expect_redirect_with_flash(
            teams_path,
            warning: "#{team.name} still needs scoring. Enter its checkpoints, or 0 if it didn't visit any."
          )
        end
      end

      context 'with invalid information' do
        it 'does not allow team to be scored' do
          team.update(
            actual_start_time: '18:00',
            phone_in_time: '20:00',
            finish_time: '23:00'
          )
          patch score_team_path(team), params: { team: { visited: '£$%' } }
          expect(response).to show_page('Score Team')
        end
      end

      context 'when actual start time has not been entered' do
        it 'does not allow team to be scored' do
          patch score_team_path(team), params: { team: { visited: visited } }
          expect_redirect_with_flash(
            log_team_path(team),
            danger: 'Please submit team start time before scoring.'
          )
        end
      end

      context 'when phone in time has not been entered' do
        it 'does not allow team to be scored' do
          team.update(actual_start_time: '18:00')
          patch score_team_path(team), params: { team: { visited: visited } }
          expect_redirect_with_flash(
            log_team_path(team),
            danger: 'Please submit phone in time (or mark as forgotten) before scoring.'
          )
        end
      end

      context 'when the team forgot to phone in' do
        it 'allows team to be scored' do
          team.update(
            actual_start_time: '18:00',
            forgot_to_phone_in: true,
            finish_time: '23:00'
          )
          patch score_team_path(team), params: { team: { visited: visited } }
          expect_redirect_with_flash(teams_path, success: 'Team score saved.')
        end
      end

      context 'when finish time has not been entered' do
        it 'does not allow team to be scored' do
          team.update(actual_start_time: '18:00', phone_in_time: '20:30')
          patch score_team_path(team), params: { team: { visited: visited } }
          expect_redirect_with_flash(
            log_team_path(team),
            danger: 'Please submit finish time (or mark as dropped out) before scoring.'
          )
        end
      end

      context 'when the team dropped out' do
        it 'allows team to be scored' do
          team.update(
            actual_start_time: '18:00',
            phone_in_time: '20:30',
            dropped_out: true,
          )
          patch score_team_path(team), params: { team: { visited: visited } }
          expect_redirect_with_flash(teams_path, success: 'Team score saved.')
        end
      end
    end

    describe 'new' do
      it 'shows the new team form' do
        get new_team_path
        expect(response).to show_page('New Team')
        expect(rendered_page).to have_css('form#new_team')
      end
    end

    describe 'create' do
      context 'with invalid information' do
        it 'does not create a team' do
          post teams_path, params: { team: { planned_start_time: '' } }
          expect(Team.count).to eq(0)
          expect(response).to show_page('New Team')
        end

        it 'keeps the chosen group' do
          post teams_path, params: { team: { group: 'explorers', planned_start_time: '' } }
          expect(rendered_page).to have_css("#team_group option[selected][value='explorers']")
        end
      end

      context 'with valid information' do
        it 'creates a team' do
          post teams_path, params: { team: {
            challenge_id: challenge.id,
            name: 'Test Team Name',
            group: :scouts,
            planned_start_time: '19:00'
          } }
          expect(Team.count).to eq(1)
          expect_redirect_with_flash(teams_path, success: 'Team created successfully.')
          expect(response.body).to include('Test Team Name')
        end
      end
    end

    describe 'edit' do
      it do
        get edit_team_path(team)
        expect(response.body).to include('Edit Team')
      end

      it 'lists the challenges newest first, then 5 hours before 8' do
        old = create(:challenge, date: Date.new(2025, 6, 14))
        create(:challenge, :eight_hour, date: Date.new(2026, 6, 13))
        create(:challenge, date: Date.new(2026, 6, 13))
        get edit_team_path(create(:team, challenge: old))
        options = rendered_page.all('#team_challenge_id option').map(&:text)
        expect(options).to eq(
          [
            'Sodbury Challenge 2026 (5 hours)',
            'Sodbury Challenge 2026 (8 hours)',
            'Sodbury Challenge 2025 (5 hours)'
          ]
        )
      end

      it 'keeps the members in the order they were added, even after one is edited' do
        first = create(:member, team: team, name: 'Member A')
        create(:member, team: team, name: 'Member B')
        first.update!(name: 'Member Z')
        get edit_team_path(team)
        names = rendered_page.all('tbody td', text: /\AMember /).map(&:text)
        expect(names).to eq(['Member Z', 'Member B'])
      end

      context 'when requested as PDF certificates' do
        it 'downloads pdf' do
          create(:member, team: team)
          get edit_team_path(team, format: :pdf)
          expect(response).to be_pdf
        end

        it 'keeps the members in the order they were added, even after one is edited' do
          first = create(:member, team: team, name: 'Member A')
          create(:member, team: team, name: 'Member B')
          first.update!(name: 'Member Z')
          get edit_team_path(team, format: :pdf)
          expect(pdf_text.grep(/\AMember /)).to eq(['Member Z', 'Member B'])
        end

        context 'when the team has no members' do
          it 'redirects to the team saying no members have been added' do
            get edit_team_path(team, format: :pdf)
            expect_redirect_with_flash(edit_team_path(team), danger: 'No members added.')
          end
        end
      end
    end

    describe 'update' do
      context 'with invalid information' do
        it 'does not update team' do
          old_name = team.name
          patch team_path(team), params: { team: { name: '' } }
          expect(response).to show_page('Edit Team')
          expect(team.name).to eq(old_name)
        end
      end

      context 'with valid information' do
        it 'updates team' do
          patch team_path(team), params: { team: { name: 'New Team Name' } }
          expect(Team.count).to eq(1)
          expect_redirect_with_flash(teams_path, success: 'Team updated successfully.')
          expect(response.body).to include('New Team Name')
        end
      end
    end

    describe 'destroy' do
      it 'destroys team' do
        delete team_path(team)
        expect(Team.count).to eq(0)
        expect_redirect_with_flash(teams_path, success: 'Team deleted successfully.')
      end
    end
  end
end
