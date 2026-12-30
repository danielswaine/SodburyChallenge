require 'rails_helper'

RSpec.describe Checkpoint, type: :request do
  let(:user) { create(:user) }
  let(:checkpoint) { create(:checkpoint) }

  context 'when logged out' do
    let(:login_message) { 'Please log in to manage checkpoints.' }

    describe 'index' do
      subject { get checkpoints_path }
      it_behaves_like 'a page requiring login'
    end

    describe 'new' do
      subject { get new_checkpoint_path }
      it_behaves_like 'a page requiring login'
    end

    describe 'edit' do
      subject { get edit_checkpoint_path(checkpoint) }
      it_behaves_like 'a page requiring login'
    end

    describe 'create' do
      subject { post checkpoints_path }
      it_behaves_like 'a page requiring login'
    end

    describe 'update' do
      subject { patch checkpoint_path(checkpoint) }
      it_behaves_like 'a page requiring login'
    end

    describe 'destroy' do
      subject { delete checkpoint_path(checkpoint) }
      it_behaves_like 'a page requiring login'
    end
  end

  context 'when logged in' do
    before { sign_in user }

    describe 'index' do
      context 'when requested as HTML' do
        it 'paginates all checkpoints' do
          create_list(:checkpoint, 40)
          get checkpoints_path
          expect(response.body).to have_selector('div.pagination')
        end

        it 'lists each checkpoint' do
          create_list(:checkpoint, 20)
          get checkpoints_path
          Checkpoint.paginate(page: 1, per_page: 20).each do |checkpoint|
            expect(response.body).to have_selector(
              'td', text: checkpoint.number
            )
          end
        end

        it 'orders by checkpoint number' do
          cp = create(:checkpoint, number: 6)
          cp2 = create(:checkpoint, number: 9)
          cp3 = create(:checkpoint, number: 1)

          get checkpoints_path
          numbers = rendered_page.all('tbody tr').map { |row| row.all('td')[0].text.strip }
          expect(numbers).to eq([cp3, cp, cp2].map { |c| c.number.to_s })
        end
      end

      context 'when requested as a PDF' do
        context 'when there are no checkpoints to display' do
          it 'redirects to checkpoints saying no checkpoints have been added' do
            get checkpoints_path(format: :pdf)
            expect_redirect_with_flash(checkpoints_path, danger: 'No checkpoints added.')
          end
        end

        context 'when there are checkpoints to display' do
          it 'downloads pdf' do
            create(:checkpoint)
            get checkpoints_path(format: :pdf)
            expect(response).to be_pdf
          end

          it 'lists the checkpoints by number, with their details' do
            create(:checkpoint, number: 20, grid_reference: '1000-0020', description: 'Old stile')
            create(:checkpoint, number: 10, grid_reference: '1000-0010', description: 'Road bridge')
            get checkpoints_path(format: :pdf)
            expect(pdf_text.last(6)).to eq(
              ['10', '1000-0010', 'Road bridge', '20', '1000-0020', 'Old stile']
            )
          end
        end
      end
    end

    describe 'new' do
      context 'when no checkpoints exist' do
        it 'suggests 1 as the checkpoint number' do
          get new_checkpoint_path
          expect(response).to show_page('New Checkpoint')
          expect(rendered_page).to have_field('Checkpoint Number', with: '1')
        end
      end

      context 'when checkpoints exist' do
        it 'suggests the next available number' do
          second_checkpoint = create(:checkpoint)
          get new_checkpoint_path
          expect(rendered_page).to have_field('Checkpoint Number', with: (second_checkpoint.number + 1).to_s)
        end
      end

      context 'when checkpoints have a gap in numbering' do
        it 'suggests one more than the highest number' do
          create(:checkpoint, number: 5)
          create(:checkpoint, number: 10)
          get new_checkpoint_path
          expect(rendered_page).to have_field('Checkpoint Number', with: '11')
        end
      end
    end

    describe 'create' do
      context 'with invalid information' do
        it 'does not create a checkpoint' do
          post checkpoints_path, params: { checkpoint: { description: '' } }
          expect(Checkpoint.count).to eq(0)
          expect(response).to show_page('New Checkpoint')
        end
      end

      context 'with valid information' do
        it 'creates a checkpoint' do
          next_number = checkpoint.number + 1
          post checkpoints_path, params: { checkpoint: {
            number: next_number,
            grid_reference: '2345-6780',
            description: 'This is a description.'
          } }
          expect(Checkpoint.count).to eq(2)
          expect_redirect_with_flash(
            checkpoints_path,
            success: "Checkpoint \##{next_number} saved."
          )
          expect(response.body).to include((checkpoint.number + 1).to_s)
        end
      end
    end

    describe 'edit' do
      it do
        get edit_checkpoint_path(checkpoint)
        expect(response.body).to include("Checkpoint \##{checkpoint.number}")
      end
    end

    describe 'update' do
      context 'with invalid information' do
        it 'does not update checkpoint' do
          old_description = checkpoint.description
          patch checkpoint_path(checkpoint), params: { checkpoint: { description: '' } }
          expect(response).to show_page("Checkpoint \##{checkpoint.number}")
          expect(checkpoint.description).to eq(old_description)
        end
      end

      context 'with valid information' do
        it 'updates checkpoint' do
          patch checkpoint_path(checkpoint), params: { checkpoint: {
            description: 'On fence'
          } }
          expect(Checkpoint.count).to eq(1)
          expect_redirect_with_flash(
            checkpoints_path,
            success: "Checkpoint \##{checkpoint.number} updated."
          )
          expect(response.body).to include('On fence')
        end
      end
    end

    describe 'destroy' do
      it 'destroys checkpoint' do
        old_number = checkpoint.number
        delete checkpoint_path(checkpoint)
        expect(Checkpoint.count).to eq(0)
        expect_redirect_with_flash(checkpoints_path, success: "Checkpoint \##{old_number} deleted.")
      end

      context 'when the checkpoint is used in a challenge' do
        before { create(:goal, checkpoint: checkpoint) }

        it 'keeps the checkpoint and its goal' do
          delete checkpoint_path(checkpoint)
          expect(Checkpoint.count).to eq(1)
          expect(Goal.count).to eq(1)
          expect_redirect_with_flash(
            checkpoints_path,
            danger: "Checkpoint \##{checkpoint.number} is used in a challenge, so it can't be deleted. " \
                    'Remove it from the challenge first.'
          )
        end
      end
    end
  end
end
