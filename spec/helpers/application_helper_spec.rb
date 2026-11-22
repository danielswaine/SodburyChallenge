require 'rails_helper'

RSpec.describe ApplicationHelper, type: :helper do
  describe 'full_title' do
    base_title = "Sodbury Challenge #{Date.current.year}".freeze
    page_name = 'About'.freeze
    let(:with_title) { full_title(page_name) }

    context 'when page_title is empty' do
      it 'should not include a page name' do
        expect(full_title).to eq(base_title)
      end
    end

    context 'when page_title is not empty' do
      it 'should include a page name' do
        expect(with_title).to include(page_name)
      end

      it 'should include a hyphen' do
        expect(with_title).to include('-')
      end

      it 'should have page title first' do
        expect(with_title).to eq(page_name + ' - ' + base_title)
      end
    end
  end
end
