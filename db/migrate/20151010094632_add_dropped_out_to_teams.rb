class AddDroppedOutToTeams < ActiveRecord::Migration[4.2]
  def change
    add_column :teams, :dropped_out, :boolean, default: false
  end
end
