class ChangeNominalToPlanned < ActiveRecord::Migration[4.2]
  def change
    rename_column :teams, :nominal_start_time, :planned_start_time
  end
end
