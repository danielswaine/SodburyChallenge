# Adds foreign keys so goals, teams and members can't be left pointing at a
# challenge, checkpoint or team that no longer exists. Rails 5 also makes
# `belongs_to` required, which such rows would fail.
#
# It doesn't delete anything: if a row's parent is missing, adding its key fails
# and the migration stops, so the row can be looked at and dealt with first.
class AddForeignKeys < ActiveRecord::Migration[4.2]
  def change
    add_foreign_key :goals, :challenges
    add_foreign_key :goals, :checkpoints
    add_foreign_key :members, :teams
    add_foreign_key :teams, :challenges
  end
end
