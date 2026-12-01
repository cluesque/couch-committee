require "test_helper"

class Tmdb::ServicesTest < ActiveSupport::TestCase
  setup do
    @client = Tmdb::Client.new(token: "test")
    @cache = ActiveSupport::Cache::MemoryStore.new
  end

  teardown do
    FakeTmdb.unreachable = false
  end

  test "movie and TV services together, each once, most prominent in the US first" do
    services = all

    assert_equal [ "Netflix", "Disney Plus", "Hulu", "Amazon Video", "Apple TV Store" ], services.first(5).map(&:name)
    assert_equal services.map(&:id).uniq, services.map(&:id)
    assert_includes services.map(&:name), "Kanopy"
    assert_includes services.map(&:name), "YouTube TV"
    assert_equal 8, services.first.id
    assert services.first.logo_path.start_with?("/")
  end

  test "the list is cached, so TMDB isn't asked again for a while" do
    all
    FakeTmdb.unreachable = true

    assert all.any?
  end

  test "when TMDB can't be reached there's no list, rather than an error" do
    FakeTmdb.unreachable = true

    assert_nil all
  end

  private
    def all
      Tmdb::Services.all(client: @client, cache: @cache)
    end
end
