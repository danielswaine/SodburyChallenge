# App users can manage the list of checkpoints, challenges and teams. They can
# also submit scores and add and remove other users.
#
# TODO: Rename :email table column to :email_address.
class User < ApplicationRecord
  # A plain name@domain address (emails are lower-cased before validation).
  # The name is dot-separated runs of the usual characters; the domain is two
  # or more dot-separated labels that don't start or end with a hyphen. No
  # comments, quoted names or IP addresses.
  EMAIL_FORMAT = %r{
    \A
    [a-z0-9!\#$%&'*+/=?^_`{|}~-]+(?:\.[a-z0-9!\#$%&'*+/=?^_`{|}~-]+)*
    @
    (?:[a-z0-9](?:[a-z0-9-]*[a-z0-9])?\.)+[a-z0-9](?:[a-z0-9-]*[a-z0-9])?
    \z
  }x

  # Add authentication functionality.
  has_secure_password

  # Perform basic input normalisation prior to validation.
  before_validation do
    # Remove surplus whitespace from the name.
    name.squish! if name.present?

    # Remove leading and trailing whitespace from the email address, and
    # convert it all to lower-case so that addresses differing only in case
    # are the same address (the unique index on email relies on this).
    self.email = email.strip.downcase if email.present?
  end

  # Validate name.
  validates :name, presence: true
  validates(
    :name,
    length: {
      in: 3..30,
      too_short: 'is too short',
      too_long: 'is too long'
    },
    if: -> { name.present? }
  )

  # Validate email address.
  validates(
    :email,
    presence: true,
    uniqueness: {
      case_sensitive: false,
      message: 'is already registered'
    }
  )
  validates(
    :email,
    length: { maximum: 254, too_long: 'is too long' },
    format: { with: EMAIL_FORMAT, message: "doesn't appear to be valid" },
    if: -> { email.present? }
  )

  # Validate password.
  validates(
    :password,
    presence: true,
    # HACK: `has_secure_password` implements presence validation for nil and
    #   empty passwords, but *not* for non-empty blanks like ' '.
    unless: -> { password.nil? || password.empty? }
  )
  validates(
    :password,
    password_strength: {
      min_entropy: 15, # Removes need for length requirement.
      use_dictionary: true, # Check against common passwords.
      message: 'is not strong enough'
    },
    if: -> { password.present? }
  )
end
