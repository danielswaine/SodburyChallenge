class IndexWithCheckpointNumber < ActiveRecord::Migration[4.2]
  def change
    add_index :checkpoints, :number, unique: true
  end
end
