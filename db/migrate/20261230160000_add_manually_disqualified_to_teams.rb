# Separates teams disqualified by a scorer from those disqualified automatically.
class AddManuallyDisqualifiedToTeams < ActiveRecord::Migration[8.1]
  include TeamsHelper # for reason_for_disqualification

  def up
    add_column :teams, :manually_disqualified, :boolean, default: false, null: false
    Team.reset_column_information
    mark_manual_disqualifications
  end

  def down
    remove_column :teams, :manually_disqualified
  end

  # A team with no automatic reason must have been disqualified by hand, as must
  # one that was never scored, because automatic reasons are only set by scoring.
  def mark_manual_disqualifications
    Team.where(disqualified: true).find_each do |team|
      manual = team.visited.blank? || reason_for_disqualification(team) == 'Disqualified'
      team.update_columns(manually_disqualified: true) if manual
    end
  end
end
