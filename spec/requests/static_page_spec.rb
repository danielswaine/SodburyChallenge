require 'rails_helper'

RSpec.describe StaticPagesController, type: :request do
  let(:user) { create(:user) }

  describe 'home' do
    it "shows this year's challenges, shortest first" do
      create(:challenge, date: 1.year.ago)
      create(:challenge, :eight_hour, date: Date.today)
      create(:challenge, date: Date.today)
      get root_path
      headings = rendered_page.all('h3').map { |h| h.text.strip }.grep(/Hour Challenge/)
      expect(headings).to eq(['5 Hour Challenge', '8 Hour Challenge'])
    end

    context 'when logged out' do
      it 'has public team information' do
        get root_path
        expect(response.body).to include('Official Start Times')
        expect(response.body).not_to include('Phone In Time')
        expect(response.body).not_to include('Status')
      end

      it 'only contains the current year\'s challenges' do
        create(:challenge, :with_team, date: Date.today)
        create(:challenge, :with_team, date: 1.year.ago)
        get root_path
        expect(response.body).to have_selector('table.table-striped', count: 1)
      end
    end

    context 'when logged in' do
      before { sign_in user }

      it 'has private content' do
        create(:challenge, :with_team, date: Date.today)
        get root_path
        expect(response.body).to include('Team Status')
        expect(response.body).to include('Phone In Time')
        expect(response.body).to include('Status')
      end

      it 'only contains the current year\'s challenges' do
        create(:challenge, :with_team, date: Date.today)
        create(:challenge, :with_team, date: 1.year.ago)
        get root_path
        expect(response.body).to have_selector('table.table-striped', count: 1)
      end
    end
  end

  describe 'results' do
    it "shows this year's published results, shortest challenge first" do
      create(:challenge, :published, :with_team, date: 1.year.ago)
      create(:challenge, :published, :with_team, :eight_hour, date: Date.today)
      create(:challenge, :published, :with_team, date: Date.today)
      get results_path
      expect(rendered_page.all('h2.panel-title').map { |h| h.text.strip })
        .to eq(['5 Hour Challenge', '8 Hour Challenge'])
    end

    context 'when logged out' do
      it 'contains the current year\'s results' do
        get results_path
        expect(response.body).to include("Official Results #{Time.now.year}")
      end

      it 'contains challenge results table if published' do
        create(:challenge, :with_team, :published, date: Date.today)
        get results_path
        expect(response.body).to have_selector('table.table-striped')
      end

      it 'does not contain challenge results table if not published' do
        create(:challenge, :with_team, date: Date.today)
        get results_path
        expect(response.body).not_to have_selector('table.table-striped')
      end

      context 'with teams from every kind of group' do
        before do
          challenge = create(:challenge, :published, date: Date.today)
          {
            'Alpha Scouts' => [:scouts, 100], 'Beta Guides' => [:guides, 90],
            'Gamma Explorers' => [:explorers, 120], 'Delta Leaders' => [:leaders, 50],
            'Epsilon Team' => [:non_competitive, 80]
          }.each do |name, (group, score)|
            create(:team, challenge: challenge, name: name, group: group, score: score)
          end
          create(:team, challenge: challenge, name: 'Zeta Scouts', group: :scouts,
                        score: 200, manually_disqualified: true)
          get results_path
        end

        let(:page) { Capybara.string(response.body) }
        let(:tables) { page.all('table.table-striped') }

        # The team names in each results table, in order.
        def names_in(table)
          table.all('tbody tr').map { |row| row.all('td')[1].text.strip }
        end

        it 'puts each group in its own section' do
          expect(page.all('h3').map { |h| h.text.strip }).to eq(
            ['Scouts & Guides', 'Explorers', 'Leaders', 'Non Competitive']
          )
          expect(names_in(tables[0])).to eq(['Alpha Scouts', 'Beta Guides'])
          expect(names_in(tables[1])).to eq(['Gamma Explorers'])
          expect(names_in(tables[2])).to eq(['Delta Leaders'])
        end

        it 'leaves disqualified teams out of the rankings and lists them as non-competitive' do
          ranked = tables.first(3).flat_map { |table| names_in(table) }
          expect(ranked).not_to include('Zeta Scouts')
          non_competitive = names_in(tables[3])
          expect(non_competitive.first).to eq('Epsilon Team (N/C)')
          expect(non_competitive.last).to eq('Zeta Scouts (Disqualified)')
        end
      end

      it 'gives the reason a team was disqualified' do
        challenge = create(:challenge, :published, date: Date.today)
        create(:team, challenge: challenge, name: 'Late Scouts', visited: '0', actual_start_time: '18:00',
                      phone_in_time: '20:30', finish_time: '23:30')
        get results_path
        expect(rendered_page).to have_css('td', text: 'Late Scouts (Disqualified: Finished late)')
      end

      it 'only contains the current year\'s challenges' do
        create(:challenge, :with_team, :published, date: Date.today)
        create(:challenge, :with_team, :published, date: 1.year.ago)
        get results_path
        expect(response.body).to have_selector('table.table-striped', count: 1)
      end
    end

    context 'when logged in' do
      before { sign_in user }

      it 'has private content' do
        create(:challenge, :with_team, date: Date.today)
        get results_path
        expect(response.body).to include('Official Results')

        # This line is split due to the \n and spaces not being matched correctly
        expect(response.body).to include(
          'These results are not visible publicly until you'
        )
        expect(response.body).to include('<a href="/challenges">publish them</a>.')
      end

      it 'contains challenge results table if published' do
        create(:challenge, :with_team, :published, date: Date.today)
        get results_path
        expect(response.body).to have_selector('table.table-striped')
      end

      it 'contains challenge results table if not published' do
        create(:challenge, :with_team, date: Date.today)
        get results_path
        expect(response.body).to have_selector('table.table-striped')
      end

      it 'only contains the current year\'s challenges' do
        create(:challenge, :with_team, date: Date.today)
        create(:challenge, :with_team, date: 1.year.ago)
        get results_path
        expect(response.body).to have_selector('table.table-striped', count: 1)
      end
    end
  end

  describe 'kit' do
    it 'has the kit list' do
      get kit_path
      expect(response).to have_http_status(:ok)
      expect(response.body).to include('Rucksack suitable for carrying your kit')
    end
  end

  describe 'rules' do
    it 'has content Rules' do
      get rules_path
      expect(response.body).to include('Rules')
    end
  end

  describe 'about' do
    it 'has content About the Challenge' do
      get about_path
      expect(response.body).to include('About the Challenge')
    end
  end

  describe 'faq' do
    it 'has frequently asked questions' do
      get faq_path
      expect(response.body).to include('Frequently Asked Questions')
    end
  end

  describe 'archive' do
    it 'links to each year with published results, newest first' do
      create(:challenge, :published, date: 1.year.ago)
      create(:challenge, date: 2.years.ago) # not published
      create(:challenge, :published, date: Date.today)
      get archive_path
      expect(rendered_page.all('h3').map { |h| h.text.strip }).to eq(
        [Date.today.year.to_s, 1.year.ago.year.to_s]
      )
    end

    it 'has the content Previous Results' do
      get archive_path
      expect(response.body).to include('Previous Results')
    end

    it 'does not contain a block if challenge not published' do
      now = Date.today
      past = now - 1.year
      create(:challenge, :published, date: now)
      create(:challenge, date: past)
      get archive_path
      expect(response.body).to have_selector('div.well.well-lg', count: 1)
      expect(response.body).to have_selector('h3.center', text: now.year, count: 1)
    end

    it 'contains a block per challenge year if published' do
      now = Date.today
      past = now - 1.year
      create(:challenge, :published, date: now)
      create(:challenge, :published, date: past)
      get archive_path
      expect(response.body).to have_selector('div.well.well-lg', count: 2)
      expect(response.body).to have_selector('h3.center', text: now.year, count: 1)
      expect(response.body).to have_selector('h3.center', text: past.year, count: 1)
    end
  end

  describe 'year_archive' do
    it "shows that year's published results, shortest challenge first" do
      now = Date.today
      create(:challenge, :published, :with_team, date: now - 1.year)
      create(:challenge, :with_team, date: now) # not published
      create(:challenge, :published, :with_team, :eight_hour, date: now)
      create(:challenge, :published, :with_team, date: now)
      get year_archive_path(year: now.year)
      expect(rendered_page.all('h2.panel-title').map { |h| h.text.strip })
        .to eq(['5 Hour Challenge', '8 Hour Challenge'])
    end

    it 'has the content year results' do
      now = Date.today
      create(:challenge, :published, date: now)
      get year_archive_path(year: now.year)
      expect(response.body).to include("#{now.year} Results")
    end

    it 'contains a table of results if published' do
      create(:challenge, :with_team, :published, date: Date.today)
      get year_archive_path(year: Date.today.year)
      expect(response.body).to have_selector('table.table-striped', count: 1)
    end

    it 'does not contain a table of results if not published' do
      create(:challenge, :with_team, date: Date.today)
      get year_archive_path(year: Date.today.year)
      expect(response.body).not_to have_selector('table.table-striped', count: 1)
    end
  end
end
