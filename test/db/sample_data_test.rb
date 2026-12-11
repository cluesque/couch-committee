require "test_helper"
require Rails.root.join("db/seeds/sample_data")

class SampleDataTest < ActiveSupport::TestCase
  test "makes two people with lists of their own and one they share" do
    SampleData.call

    alice = User.find_by!(email: "alice@example.com")
    bob = User.find_by!(email: "bob@example.com")
    assert_equal [ "Just Me", "Movie Night" ], alice.lists.order(:name).pluck(:name)
    assert_equal [ "Just Me", "Movie Night" ], bob.lists.order(:name).pluck(:name)
    assert_equal alice.lists.find_by(name: "Movie Night"), bob.lists.find_by(name: "Movie Night")
    assert_not_equal alice.lists.find_by(name: "Just Me"), bob.lists.find_by(name: "Just Me")

    movie_night = alice.lists.find_by!(name: "Movie Night")
    assert_includes movie_night.users.pluck(:email), "casey@example.com"
    assert_equal ListEntry.states.keys.sort, ListEntry.distinct.pluck(:state).sort
    assert movie_night.list_entries.active.any?(&:upcoming?)
  end

  test "running it again changes nothing" do
    SampleData.call

    assert_no_difference [ "User.count", "List.count", "Title.count", "ListEntry.count", "Viewing.count", "Tag.count" ] do
      SampleData.call
    end
  end

  test "leaves people who already exist as they are" do
    alice = create(:user, email: "alice@example.com", display_name: "Real Alice")

    SampleData.call

    assert_equal "Real Alice", alice.reload.display_name
    assert_equal [ "Just Me", "Movie Night" ], alice.lists.order(:name).pluck(:name)
  end
end
