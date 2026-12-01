# A streaming or rental service someone uses, known by its TMDB watch-provider ID.
class UserService < ApplicationRecord
  belongs_to :user

  validates :provider_id, numericality: { only_integer: true, greater_than: 0 },
    uniqueness: { scope: :user_id }
end
