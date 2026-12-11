# Runs in every environment (bin/rails db:seed, and db:setup / db:reset), so it must stay
# idempotent. The app needs no seed records to run. Development gets sample people and lists to
# click around with, which you sign in as through Dev sign-in (see db/seeds/sample_data.rb).
require_relative "seeds/sample_data"

SampleData.call if Rails.env.development?
