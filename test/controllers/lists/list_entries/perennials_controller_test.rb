require "test_helper"

class Lists::ListEntries::PerennialsControllerTest < ActionDispatch::IntegrationTest
  setup do
    @user = create(:user)
    @list = create(:list, members: [ @user ], name: "Christmas")
    @entry = @list.add(create(:movie, name: "Elf"))
    sign_in_as @user
  end

  test "an entry's page offers to bring it back every year" do
    get list_list_entry_path(@list, @entry)

    assert_select ".perennial form[action=?] button", list_list_entry_perennial_path(@list, @entry),
      text: "Bring it back every year"
  end

  test "marking an entry perennial" do
    post list_list_entry_perennial_path(@list, @entry)

    assert_redirected_to list_list_entry_path(@list, @entry)
    assert_equal "Elf will come back to Christmas every year.", flash[:notice]
    assert @entry.reload.perennial?

    follow_redirect!
    assert_select ".perennial", text: /Once it's watched, it comes back to Christmas the next year/
    assert_select ".perennial button", text: "Stop it coming back"
  end

  test "a watched perennial's page says when it's back" do
    @entry.update!(perennial: true)
    WatchRecorder.call(@entry, episode: @entry.title.episodes.first, date: Date.new(2026, 12, 20))

    get list_list_entry_path(@list, @entry)

    assert_select ".perennial", text: /Back on Christmas around October 2027/
  end

  test "opening a due perennial's old page brings it back, and points to the new entry" do
    @entry.update!(perennial: true)
    WatchRecorder.call(@entry, episode: @entry.title.episodes.first, date: Date.new(2026, 12, 20))

    travel_to Date.new(2027, 10, 20) do
      get list_list_entry_path(@list, @entry)
    end

    back = @list.list_entries.active.sole
    assert back.perennial?
    assert_select "a[href=?]", list_list_entry_path(@list, back), text: "see where it's up to"
    assert_select ".perennial", count: 0
  end

  test "stopping a perennial coming back" do
    @entry.update!(perennial: true)

    delete list_list_entry_perennial_path(@list, @entry)

    assert_redirected_to list_list_entry_path(@list, @entry)
    assert_equal "Elf won't come back to Christmas on its own.", flash[:notice]
    assert_not @entry.reload.perennial?
  end

  test "a removed entry can't be made perennial, and doesn't offer it" do
    @entry.cancel

    get list_list_entry_path(@list, @entry)
    assert_select ".perennial", count: 0

    post list_list_entry_perennial_path(@list, @entry)
    assert_response :not_found
    assert_not @entry.reload.perennial?
  end

  test "an earlier watch-through, superseded by a rewatch, doesn't offer it" do
    @entry.update!(state: :watched)
    @list.add(@entry.title)

    get list_list_entry_path(@list, @entry)

    assert_select ".perennial", count: 0
  end

  test "someone else's entry can't be made perennial" do
    others = create(:list)
    entry = others.add(create(:movie))

    post list_list_entry_perennial_path(others, entry)
    assert_response :not_found

    entry.update!(perennial: true)
    delete list_list_entry_perennial_path(others, entry)
    assert_response :not_found
    assert entry.reload.perennial?
  end
end
