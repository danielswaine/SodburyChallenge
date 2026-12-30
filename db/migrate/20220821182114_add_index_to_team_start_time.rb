class AddIndexToTeamStartTime < ActiveRecord::Migration[4.2]
  def change
    add_index :teams, %i[challenge_id planned_start_time], unique: true
  end
end
