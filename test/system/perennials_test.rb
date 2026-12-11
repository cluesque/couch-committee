require "application_system_test_case"

class PerennialsTest < ApplicationSystemTestCase
  test "a Christmas movie comes back to the list the next year" do
    travel_to Date.new(2026, 12, 1)
    pat = create(:user)
    list = create(:list, members: [ pat ], name: "Christmas")
    list.add(create(:movie, name: "Elf"))
    sign_in_as pat

    visit list_path(list)
    click_on "Elf"
    click_on "Bring it back every year"
    assert_text "Elf will come back to Christmas every year."

    click_on "Mark as watched…"
    within("turbo-frame#watch") do
      fill_in "Watched on", with: Date.new(2026, 12, 24)
      click_on "Mark watched"
    end
    assert_text "It'll be back on Christmas around October 2027."
    assert_text "All caught up."
    within(".coming-back") { assert_text "Elf" }

    travel_to Date.new(2027, 10, 24)
    visit list_path(list)
    within("ol") { assert_link "Elf" }
    assert_no_selector ".coming-back"
  ensure
    travel_back
  end
end
