require "test_helper"

class UserServiceTest < ActiveSupport::TestCase
  test "factory builds a valid service" do
    assert build(:user_service).valid?
  end

  test "the provider is a TMDB provider ID" do
    assert_not build(:user_service, provider_id: nil).valid?
    assert_not build(:user_service, provider_id: 0).valid?
  end

  test "someone has each service once, but others can have it too" do
    service = create(:user_service, provider_id: 8)

    assert_not build(:user_service, user: service.user, provider_id: 8).valid?
    assert build(:user_service, provider_id: 8).valid?
  end
end
