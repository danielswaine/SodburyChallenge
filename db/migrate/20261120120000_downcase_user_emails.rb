# Users' email addresses are now stored fully lower-cased, so the unique index
# on users.email also stops addresses that differ only in case.
class DowncaseUserEmails < ActiveRecord::Migration[4.2]
  # A bare model, so this migration doesn't depend on User's callbacks or
  # validations as they change over time.
  class MigrationUser < ActiveRecord::Base
    self.table_name = 'users'
  end

  def up
    clashes = MigrationUser.all.group_by { |u| u.email.to_s.strip.downcase }
                           .select { |_email, users| users.size > 1 }
    if clashes.any?
      details = clashes.map { |email, users| "#{email} (user ids #{users.map(&:id).join(', ')})" }
      raise "Can't lower-case user emails, these addresses differ only in case: " \
            "#{details.join('; ')}. Merge or change them, then re-run the migration."
    end

    MigrationUser.find_each do |user|
      lowered = user.email.to_s.strip.downcase
      user.update_column(:email, lowered) unless lowered == user.email
    end
  end

  def down
    # The original capitalisation isn't kept, and lower-cased addresses still
    # work, so there's nothing to undo.
  end
end
