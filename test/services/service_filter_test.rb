require "test_helper"

class ServiceFilterTest < ActiveSupport::TestCase
  HULU, APPLE_TV_STORE, PARAMOUNT = 15, 2, 2303

  setup do
    list = create(:list)
    @arrival = list.add(create(:movie, name: "Arrival", tmdb_id: 329865))
    @bear = list.add(create(:season, name: "The Bear", tmdb_id: 136315, season: 2))
    @nowhere = list.add(create(:movie, name: "Nowhere", tmdb_id: 1))
    @by_hand = list.add(create(:movie, name: "By hand", tmdb_id: nil))
    @entries = [ @arrival, @bear, @nowhere, @by_hand ]
  end

  teardown do
    FakeTmdb.unreachable = false
  end

  test "keeps what's on my services, in order" do
    assert_equal [ @arrival, @bear ], filter([ HULU, APPLE_TV_STORE ], "any")
  end

  test "streaming only leaves out what my services only rent or sell" do
    assert_equal [ @bear ], filter([ HULU, APPLE_TV_STORE ], "stream")
    assert_equal [ @arrival, @bear ], filter([ HULU, PARAMOUNT ], "stream")
  end

  test "streaming or renting leaves out what my services only sell" do
    assert_equal [ @arrival ], filter([ APPLE_TV_STORE ], "stream_or_rent")
  end

  test "titles entered by hand can't be on anyone's services" do
    assert_not_includes filter([ HULU, APPLE_TV_STORE, PARAMOUNT ], "any"), @by_hand
  end

  test "titles that aren't out yet stay, since no service has them yet" do
    soon = create(:movie, name: "Soon", tmdb_id: 2)
    soon.episodes.first.update!(available_on: 1.month.from_now.to_date)
    upcoming = create(:list).add(soon)

    assert_equal [ upcoming ], ServiceFilter.call([ upcoming ], provider_ids: [ HULU ], way: "stream", client: Tmdb::Client.new(token: "test"))
  end

  test "each show is looked up once, however many of its seasons are listed" do
    other_season = create(:list).add(create(:season, name: "The Bear", tmdb_id: 136315, season: 1))
    requests = 0
    client = Tmdb::Client.new(token: "test")
    client.define_singleton_method(:watch_providers) { |*args| requests += 1; super(*args) }

    assert_equal [ @bear, other_season ], ServiceFilter.call([ @bear, other_season ], provider_ids: [ HULU ], way: "any", client: client)
    assert_equal 1, requests
  end

  test "when TMDB can't be reached there's no answer, so nothing gets hidden by mistake" do
    FakeTmdb.unreachable = true

    assert_nil filter([ HULU ], "any")
  end

  private
    def filter(provider_ids, way)
      ServiceFilter.call(@entries, provider_ids: provider_ids, way: way, client: Tmdb::Client.new(token: "test"))
    end
end
