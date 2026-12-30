# Be sure to restart your server when you modify this file.

# Configure sensitive parameters which will be filtered from the log file.
# 'user.name' matches only the name inside user[...], so team names are still logged.
# SimUniqueName is the tracker's phone number.
Rails.application.config.filter_parameters += [
  :password, :email, :token, 'user.name', 'member.name'
]
