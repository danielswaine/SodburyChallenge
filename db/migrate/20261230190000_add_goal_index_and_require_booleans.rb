# Makes the database refuse a checkpoint added twice to a challenge, and blank yes/no columns.
class AddGoalIndexAndRequireBooleans < ActiveRecord::Migration[8.1]
  def change
    add_index :goals, [:challenge_id, :checkpoint_id], unique: true

    change_column_null :goals, :start_point, false
    change_column_null :goals, :compulsory, false
    change_column_null :challenges, :published, false
    change_column_null :users, :admin, false
    change_column_null :teams, :disqualified, false
    change_column_null :teams, :dropped_out, false
    change_column_null :teams, :forgot_to_phone_in, false
  end
end
