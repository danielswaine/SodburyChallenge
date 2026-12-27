class DefaultDisqualifiedToFalse < ActiveRecord::Migration[4.2]
  def up
    change_column :teams, :disqualified, :boolean, default: false
  end
  def down
    change_column :teams, :disqualified, :boolean, default: nil
  end
end
