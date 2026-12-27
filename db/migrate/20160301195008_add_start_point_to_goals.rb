class AddStartPointToGoals < ActiveRecord::Migration[4.2]
  def change
    add_column :goals, :start_point, :boolean
  end
end
