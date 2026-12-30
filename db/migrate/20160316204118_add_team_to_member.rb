class AddTeamToMember < ActiveRecord::Migration[4.2]
  def change
    add_reference :members, :team, index: true, foreign_key: true
  end
end
