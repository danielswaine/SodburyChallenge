class RemoveIndexFromUsersEmail < ActiveRecord::Migration[4.2]
  def change
    remove_index :users, column: :email
  end
end
