FactoryBot.define do
  factory :user_service do
    user
    sequence(:provider_id) { |n| 1000 + n }
  end
end
