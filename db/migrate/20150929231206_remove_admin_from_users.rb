class RemoveAdminFromUsers < ActiveRecord::Migration[4.2]
  def change
    remove_column :users, :admin, :boolean
  end
end
