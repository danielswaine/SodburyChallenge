class CreateMembers < ActiveRecord::Migration[4.2]
  def change
    create_table :members do |t|
      t.text :name

      t.timestamps null: false
    end
  end
end
