require "application_system_test_case"

class RecommendationsTest < ApplicationSystemTestCase
  setup do
    @pat = create(:user)
    @list = create(:list, members: [ @pat ], name: "Movie night")
    sign_in_as @pat
  end

  test "Add asks first, with room to say why" do
    visit new_list_list_entry_path(@list)
    fill_in "Search movies and shows", with: "baby reindeer"
    click_on "Search"
    click_on "Add Baby Reindeer"

    within ".modal.show" do
      assert_text "Add Baby Reindeer to Movie night?"
      fill_in "Why this one? (optional)", with: "Unsettling, in a good way"
      click_on "Add"
    end

    assert_text "Added Baby Reindeer."
    within("ol") { assert_text "“Unsettling, in a good way”" }
  end

  test "a season's Add asks first too" do
    visit new_list_list_entry_path(@list, q: "the bear")
    click_on "Seasons of The Bear"
    click_on "Add The Bear: Season 1"

    within ".modal.show" do
      fill_in "Why this one? (optional)", with: "Sam says it's the best show on TV"
      find_field("Why this one? (optional)").send_keys(:enter)
    end

    assert_text "Added The Bear."
    within("ol") { assert_text "“Sam says it's the best show on TV”" }
  end

  test "never mind closes the dialog without adding anything" do
    visit new_list_list_entry_path(@list, q: "arrival")
    click_on "Add Arrival", match: :first
    within(".modal.show") { click_on "Never mind" }

    assert_no_selector ".modal.show"
    assert_selector "h1", text: "Add to Movie night"
    assert_equal 0, @list.list_entries.count
  end

  test "leaving with the dialog open (like a phone's back button) doesn't strand it there" do
    visit list_path(@list)
    click_on "Add a title"
    fill_in "Search movies and shows", with: "arrival"
    click_on "Search"
    click_on "Add Arrival", match: :first
    assert_selector ".modal.show"

    go_back
    assert_selector "h1", text: "Add to Movie night"
    go_forward

    assert_selector "li", text: "Arrival"
    assert_no_selector ".modal.show"
    assert_no_selector ".modal-backdrop"
    click_on "Add Arrival", match: :first
    assert_selector ".modal.show", text: "Add Arrival to Movie night?"
  end

  test "editing a recommendation in place" do
    entry = @list.add(create(:movie, name: "Arrival"))
    visit list_list_entry_path(@list, entry)

    click_on "Add a recommendation"
    within "turbo-frame#recommendation" do
      fill_in "Why it's on the list (optional)", with: "Pat loved it"
      click_on "Save"
    end

    assert_text "Saved."
    assert_selector "turbo-frame#recommendation blockquote", text: "“Pat loved it”"
  end
end
