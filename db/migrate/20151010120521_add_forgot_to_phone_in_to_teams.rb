class AddForgotToPhoneInToTeams < ActiveRecord::Migration[4.2]
  def change
    add_column :teams, :forgot_to_phone_in, :boolean, default: false
  end
end
