require "application_system_test_case"

class MyServicesTest < ApplicationSystemTestCase
  test "picking my services narrows a list to what I can watch on them" do
    pat = create(:user)
    list = create(:list, members: [ pat ], name: "Movie night")
    list.add(create(:movie, name: "Arrival", tmdb_id: 329865))
    list.add(create(:season, name: "The Bear", tmdb_id: 136315))
    sign_in_as pat

    visit list_path(list)
    within("ol") { assert_text "Arrival" }
    click_on "Pick your services"

    assert_selector "h1", text: "My services"
    check "Hulu"
    check "Apple TV Store"
    assert_no_text "Criterion Channel"
    click_on "Show all services"
    assert_text "Criterion Channel"
    assert_no_button "Show all services"
    click_on "Save"

    assert_text "Saved your services."
    assert_selector ".services-filter .dropdown-toggle", text: "On my services"
    within("ol") do
      assert_text "Arrival"
      assert_text "The Bear"
    end

    click_on "On my services"
    within(".services-filter .dropdown-menu") { click_link "Stream on my services" }

    assert_selector ".services-filter .dropdown-toggle", text: "Stream on my services"
    within("ol") do
      assert_text "The Bear"
      assert_no_text "Arrival"
    end
  end
end
