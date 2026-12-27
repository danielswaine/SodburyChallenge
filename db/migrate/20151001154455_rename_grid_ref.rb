class RenameGridRef < ActiveRecord::Migration[4.2]
  def change
    rename_column :checkpoints, :grid_ref, :grid_reference
  end
end
