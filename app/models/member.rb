class Member < ApplicationRecord
  belongs_to :team, inverse_of: :members

  validates :name, presence: true
end
