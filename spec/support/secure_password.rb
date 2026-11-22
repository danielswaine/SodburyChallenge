# Hash passwords at bcrypt's lowest cost in tests. At the default cost every
# user created and every login takes tens of milliseconds, which adds up across
# the request specs (each logs in).
ActiveModel::SecurePassword.min_cost = true
