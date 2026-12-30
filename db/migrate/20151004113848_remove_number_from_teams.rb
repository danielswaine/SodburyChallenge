class RemoveNumberFromTeams < ActiveRecord::Migration[4.2]
  def change
    remove_column :teams, :number, :integer
  end
end
