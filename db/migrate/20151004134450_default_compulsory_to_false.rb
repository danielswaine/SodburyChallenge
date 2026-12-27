class DefaultCompulsoryToFalse < ActiveRecord::Migration[4.2]
  def up
    change_column :goals, :compulsory, :boolean, default: false
  end
  def down
    change_column :goals, :compulsory, :boolean, default: nil
  end
end
