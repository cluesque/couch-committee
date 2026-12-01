require "test_helper"

class Lists::ListEntriesControllerTest < ActionDispatch::IntegrationTest
  setup do
    @user = create(:user)
    @list = create(:list, members: [ @user ], name: "Movie night")
    sign_in_as @user
  end

  teardown do
    FakeTmdb.unreachable = false
  end

  test "the list links to adding a title" do
    get list_path(@list)

    assert_select "a[href=?]", new_list_list_entry_path(@list), text: "Add a title"
  end

  test "searching finds movies on TMDB, each with an Add button" do
    get new_list_list_entry_path(@list, q: "arrival")

    assert_response :success
    assert_equal "Arrival", result_names.first
    assert_select "ul:first-of-type li:first-child", text: /2016/
    assert_select "button[aria-label='Add Arrival'][data-bs-toggle=modal]", "Add"
    assert_select "a.result-details[href=?]", preview_list_list_entries_path(@list, tmdb_movie_id: 329865, q: "arrival")
  end

  test "each Add button asks first, with room for a recommendation" do
    get new_list_list_entry_path(@list, q: "arrival")

    target = css_select("button[aria-label='Add Arrival']").first["data-bs-target"]
    assert_select ".modal#{target}" do
      assert_select "h2", "Add Arrival to Movie night?"
      assert_select "form[action=?][method=post]", list_list_entries_path(@list) do
        assert_select "input[type=hidden][name=tmdb_movie_id][value='329865']"
        assert_select "input[type=hidden][name=q][value=arrival]"
        assert_select "label", "Why this one? (optional)"
        assert_select "input[type=text][name=recommendation][maxlength='500']"
        assert_select "input[type=submit][value=Add]"
      end
    end
  end

  test "a show leads to its seasons rather than an Add button" do
    get new_list_list_entry_path(@list, q: "the bear")

    assert_equal "The Bear", result_names.first
    assert_select "a[href=?]", seasons_list_list_entries_path(@list, tmdb_show_id: 136315, q: "the bear"), text: "Seasons ›"
    assert_select "button[aria-label='Add The Bear']", count: 0
    assert_not_includes result_names, "Bart the Bear"
  end

  test "a show with only one season can be added straight from the results" do
    get new_list_list_entry_path(@list, q: "baby reindeer")

    assert_equal "Baby Reindeer", result_names.first
    assert_select "button[aria-label='Add Baby Reindeer']", "Add"
    assert_select ".modal form" do
      assert_select "input[name=tmdb_show_id][value='241259']"
      assert_select "input[name=season][value='1']"
    end
    assert_select "a", text: "Seasons ›", count: 0
  end

  test "shows TMDB can't tell us more about keep the season picker" do
    get new_list_list_entry_path(@list, q: "the bear")

    # FakeTmdb has no details for Masha and the Bear (46080), so its season count is unknown.
    assert_select "a[href=?]", seasons_list_list_entries_path(@list, tmdb_show_id: 46080, q: "the bear"), text: "Seasons ›"
  end

  test "adding a one-season show imports its season" do
    post list_list_entries_path(@list, season: 1), params: { tmdb_show_id: 241259, recommendation: "Unsettling" }

    assert_equal "Added Baby Reindeer.", flash[:notice]
    entry = @list.list_entries.sole
    assert_equal [ 241259, 1, "Unsettling" ], [ entry.title.tmdb_id, entry.title.season, entry.recommendation ]
  end

  test "a one-season show already on the list says so" do
    @list.add(Tmdb::Importer.new(client: Tmdb::Client.new(token: "test")).import_season(241259, 1))

    get new_list_list_entry_path(@list, q: "baby reindeer")

    assert_select "ul:first-of-type li:first-child", text: /On this list/
    assert_select "ul:first-of-type li:first-child button", count: 0
  end

  test "nothing is listed until there's a search" do
    get new_list_list_entry_path(@list)

    assert_select "li", count: 0
  end

  test "a search nothing matches says so" do
    get new_list_list_entry_path(@list, q: "no such title anywhere")

    assert_select "p", text: /No movies or shows match/
  end

  test "titles entered by hand before TMDB still turn up, until they're linked" do
    hand_entered = create(:season, name: "The Bear", season: 2, tmdb_id: nil)
    create(:season, name: "The Bear", season: 1, tmdb_id: 136315)

    get new_list_list_entry_path(@list, q: "bear")

    assert_select "h2", "Entered by hand"
    assert_select "button[aria-label='Add The Bear: Season 2']"
    assert_select ".modal input[name=title_id][value=?]", hand_entered.id.to_s
    assert_select ".modal input[name=title_id]", count: 1
  end

  test "SQL wildcards in the search are taken literally" do
    create(:movie, name: "Arrival", tmdb_id: nil)

    get new_list_list_entry_path(@list, q: "%")

    assert_select "h2", text: "Entered by hand", count: 0
  end

  test "a movie already active on the list says so instead of offering Add" do
    @list.add(import_movie)

    get new_list_list_entry_path(@list, q: "arrival")

    assert_select "ul:first-of-type li:first-child", text: /On this list/
    assert_select "ul:first-of-type li:first-child button", count: 0
  end

  test "when TMDB can't be reached, the search says so" do
    FakeTmdb.unreachable = true

    get new_list_list_entry_path(@list, q: "arrival")

    assert_response :success
    assert_select ".alert-danger", "Couldn't reach TMDB just now. Please try again."
    assert_select "p", text: /No movies or shows match/, count: 0
  end

  test "a show's seasons each have an Add button, without specials" do
    get seasons_list_list_entries_path(@list, tmdb_show_id: 136315, q: "the bear")

    assert_response :success
    assert_select "h1", "The Bear"
    assert_equal [ "Season 1", "Season 2", "Season 3", "Season 4", "Season 5" ], css_select(".title-name").map(&:text)
    assert_select "li:first-child", text: /2022 · 8 episodes/
    assert_select "li:first-child button[aria-label='Add The Bear: Season 1']"
    assert_select "li:first-child .modal form" do
      assert_select "input[name=tmdb_show_id][value='136315']"
      assert_select "input[name=season][value='1']"
      assert_select "input[name=q][value=?]", "the bear"
    end
    assert_select "li:first-child a.result-details[href=?]",
      preview_list_list_entries_path(@list, tmdb_show_id: 136315, season: 1, q: "the bear", from: "seasons")
    assert_select "a[href=?]", new_list_list_entry_path(@list, q: "the bear"), text: "← Search results"
  end

  test "a season already active on the list says so" do
    @list.add(Tmdb::Importer.new(client: Tmdb::Client.new(token: "test")).import_season(136315, 1))

    get seasons_list_list_entries_path(@list, tmdb_show_id: 136315)

    assert_select "li:first-child", text: /On this list/
    assert_select "li:first-child button", count: 0
  end

  test "when TMDB can't be reached, the seasons page sends you back to search" do
    FakeTmdb.unreachable = true

    get seasons_list_list_entries_path(@list, tmdb_show_id: 136315, q: "the bear")

    assert_redirected_to new_list_list_entry_path(@list, q: "the bear")
    assert_equal "Couldn't reach TMDB just now. Please try again.", flash[:alert]
  end

  test "adding a TMDB movie imports it and puts it at the end of the list, not yet started" do
    @list.add(create(:movie, name: "First"))

    assert_difference [ "Title.count", "@list.list_entries.count" ], 1 do
      post list_list_entries_path(@list), params: { tmdb_movie_id: 329865, q: "arrival" }
    end

    assert_redirected_to list_path(@list)
    assert_equal "Added Arrival.", flash[:notice]
    follow_redirect!
    assert_equal [ "First", "Arrival" ], css_select("ol > li .fw-medium").map(&:text)
    assert @list.list_entries.find_by!(title: Title.find_by!(tmdb_id: 329865)).not_started?
  end

  test "adding a movie that's already in the catalog reuses it" do
    import_movie

    assert_no_difference "Title.count" do
      post list_list_entries_path(@list), params: { tmdb_movie_id: 329865 }
    end
    assert_equal "Added Arrival.", flash[:notice]
  end

  test "adding a season imports it with its episodes" do
    post list_list_entries_path(@list), params: { tmdb_show_id: 136315, season: 1, q: "the bear" }

    assert_equal "Added The Bear.", flash[:notice]
    season = @list.list_entries.sole.title
    assert_equal [ 136315, 1, 8 ], [ season.tmdb_id, season.season, season.episodes.count ]
  end

  test "adding a movie with a recommendation" do
    post list_list_entries_path(@list), params: { tmdb_movie_id: 329865, recommendation: "Pat loved it" }

    assert_equal "Pat loved it", @list.list_entries.sole.recommendation
  end

  test "adding a season with a recommendation" do
    post list_list_entries_path(@list), params: { tmdb_show_id: 136315, season: 1, recommendation: "So good" }

    assert_equal "So good", @list.list_entries.sole.recommendation
  end

  test "a recommendation that's too long is refused, keeping the search" do
    long = "a" * 501

    assert_no_difference "ListEntry.count" do
      post list_list_entries_path(@list), params: { tmdb_movie_id: 329865, q: "arrival", recommendation: long }
    end

    assert_redirected_to new_list_list_entry_path(@list, q: "arrival")
    assert_match(/Couldn't add Arrival: Recommendation is too long/, flash[:alert])
  end

  test "a title already in the catalog can be added by its ID" do
    movie = create(:movie, name: "Arrival", tmdb_id: nil)

    post list_list_entries_path(@list), params: { title_id: movie.id }

    assert_equal "Added Arrival.", flash[:notice]
  end

  test "adding a title that's already active is refused" do
    @list.add(import_movie)

    assert_no_difference "ListEntry.count" do
      post list_list_entries_path(@list), params: { tmdb_movie_id: 329865, q: "Arr" }
    end

    assert_redirected_to new_list_list_entry_path(@list, q: "Arr")
    assert_equal "Arrival is already on this list.", flash[:alert]
  end

  test "when TMDB fails while adding, nothing is added and the search says so" do
    FakeTmdb.unreachable = true

    assert_no_difference [ "Title.count", "ListEntry.count" ] do
      post list_list_entries_path(@list), params: { tmdb_movie_id: 329865, q: "arrival" }
    end

    assert_redirected_to new_list_list_entry_path(@list, q: "arrival")
    assert_equal "Couldn't reach TMDB just now. Please try again.", flash[:alert]
  end

  test "each list row links to the entry's details" do
    entry = @list.add(create(:movie, name: "Arrival"))

    get list_path(@list)

    assert_select "li a[href=?]", list_list_entry_path(@list, entry), text: /Arrival/
  end

  test "an entry's details show its progress through the season" do
    season = create(:season, name: "The Bear", season: 3, episode_count: 3)
    entry = @list.add(season)
    WatchRecorder.call(entry, episode: season.episodes.first, date: Date.new(2026, 10, 12))

    get list_list_entry_path(@list, entry)

    assert_response :success
    assert_select "h1", "The Bear: Season 3"
    assert_select "p", text: /Series · 2026/
    assert_select "p", text: /In progress · Last watched Oct 12/
    assert_equal [ "Watched: #{season.episodes.first.label}", "#{season.episodes.second.label} Next", season.episodes.third.label ],
      css_select("ol li .episode-label").map { |item| item.text.gsub("✓", "").squish }
    assert_select "li .badge", text: "Next", count: 1
  end

  test "an unwatched movie's details don't say it's not started, but a season's do" do
    movie = @list.add(create(:movie, name: "Arrival"))
    season = @list.add(create(:season, name: "The Bear", season: 3))

    get list_list_entry_path(@list, movie)
    assert_select "p", text: /Not started/, count: 0

    get list_list_entry_path(@list, season)
    assert_select "p", text: /Not started/
  end

  test "an entry from another list is not found under this one" do
    other = create(:list, members: [ @user ]).add(create(:movie))

    get list_list_entry_path(@list, other)

    assert_response :not_found
  end

  test "reordering saves the new order" do
    first, second, third = %w[ First Second Third ].map { |name| @list.add(create(:movie, name: name)) }

    patch reorder_list_list_entries_path(@list),
      params: { list_entry_ids: [ third.id, first.id, second.id ] }, as: :json

    assert_response :no_content
    get list_path(@list)
    assert_equal [ "Third", "First", "Second" ], css_select("ol > li .fw-medium").map(&:text)
  end

  test "reordering a filtered list leaves the hidden entries where they were" do
    first, series, second = [ create(:movie, name: "First"), create(:season, name: "Show"), create(:movie, name: "Second") ].map { |title| @list.add(title) }

    patch reorder_list_list_entries_path(@list), params: { list_entry_ids: [ second.id, first.id ] }, as: :json

    get list_path(@list)
    assert_equal [ "Second", "Show", "First" ], css_select("ol > li .fw-medium").map(&:text)
  end

  test "someone else's list can't be reordered" do
    others = create(:list)
    a, b = 2.times.map { others.add(create(:movie)) }

    patch reorder_list_list_entries_path(others), params: { list_entry_ids: [ b.id, a.id ] }, as: :json

    assert_response :not_found
    assert_equal [ a, b ], others.list_entries.order(:sequence).to_a
  end

  test "someone else's list can't be searched or added to" do
    others = create(:list)

    get new_list_list_entry_path(others)
    assert_response :not_found

    post list_list_entries_path(others), params: { title_id: create(:movie).id }
    assert_response :not_found
    assert_empty others.list_entries
  end

  private
    # The TMDB results (the first list on the page).
    def result_names
      css_select("ul:first-of-type li .title-name").map(&:text)
    end

    def import_movie
      Tmdb::Importer.new(client: Tmdb::Client.new(token: "test")).import_movie(329865)
    end
end
