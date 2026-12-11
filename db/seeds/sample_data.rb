# Sample people, lists, and watches for clicking around a fresh development database. Sign in as
# alice@example.com or bob@example.com with Dev sign-in. Running it again leaves what's already
# there alone, so it's safe after you've changed things, and it never touches the network.
class SampleData
  PEOPLE = [
    { email: "alice@example.com", display_name: "Alice Sample" },
    { email: "bob@example.com", display_name: "Bob Sample" }
  ].freeze
  # Added to the shared list by email but never signed in, so it shows how an invite looks.
  INVITED_EMAIL = "casey@example.com"

  # Answers the TMDB importer from the recorded responses the tests use, so these titles look
  # like real imports (posters, cast, episodes) without TMDB credentials.
  class RecordedTmdb
    RESPONSES = Rails.root.join("test/fixtures/files/tmdb")

    def movie(id) = read("movie-#{id}")
    def tv(id) = read("tv-#{id}")
    def season(id, number) = read("tv-#{id}-season-#{number}")

    private
      def read(name)
        JSON.parse(RESPONSES.join("#{name}.json").read)
      end
  end

  def self.call
    new.call
  end

  def call
    ActiveRecord::Base.transaction do
      alice, bob = PEOPLE.map { |person| sample_user(**person) }

      alice_just_me(alice)
      bob_just_me(bob)
      movie_night(alice, bob)
    end
  end

  private
    def alice_just_me(alice)
      sample_list(List::JUST_ME, [ alice ]) do |list|
        list.add(arrival, recommendation: "Everyone says the ending is worth it.")
        list.add(paddington_2)
        WatchRecorder.call(list.add(grand_budapest), episode: grand_budapest.episodes.first, date: 3.weeks.ago.to_date)
      end
    end

    def bob_just_me(bob)
      sample_list(List::JUST_ME, [ bob ]) do |list|
        reindeer = list.add(baby_reindeer, recommendation: "Intense, apparently. Not one for movie night.")
        baby_reindeer.episodes.first(2).each.with_index do |episode, index|
          WatchRecorder.call(reindeer, episode: episode, date: (4 - index).days.ago.to_date)
        end
        list.add(stargazers)
        list.add(paddington_2).cancel(note: "Watched it on a plane.")
      end
    end

    def movie_night(alice, bob)
      sample_list("Movie Night", [ alice, bob ], description: "Things we want to watch together.") do |list|
        list.invite(INVITED_EMAIL)
        cozy = list.tags.create!(name: "Cozy", color: "green")
        alice_pick = list.tags.create!(name: "Alice+", color: "purple")

        season_one = list.add(the_bear(1), recommendation: "Bob's coworker won't stop talking about it.")
        the_bear(1).episodes.each.with_index do |episode, index|
          WatchRecorder.call(season_one, episode: episode, date: (40 - index * 2).days.ago.to_date)
        end

        season_two = list.add(the_bear(2))
        the_bear(2).episodes.first(3).each.with_index do |episode, index|
          WatchRecorder.call(season_two, episode: episode, date: (10 - index * 3).days.ago.to_date)
        end

        list.add(arrival).tags << alice_pick
        list.add(paddington_2, recommendation: "For a rainy Sunday.").tags << cozy
        list.add(grand_budapest).tags << [ cozy, alice_pick ]
        list.add(stargazers)
      end
    end

    def sample_user(email:, display_name:)
      User.find_or_create_by!(email: email) do |user|
        user.display_name = display_name
        user.welcomed_at = Time.current
      end
    end

    # Makes and fills the list only if its first member isn't already on one by that name.
    def sample_list(name, members, description: nil)
      return if members.first.lists.exists?(name: name)

      list = List.create!(name: name, description: description)
      members.each { |user| list.list_memberships.create!(user: user) }
      yield list
    end

    def importer
      @importer ||= Tmdb::Importer.new(client: RecordedTmdb.new)
    end

    def arrival
      @arrival ||= Title.find_by(kind: :movie, tmdb_id: 329865) || importer.import_movie(329865)
    end

    def the_bear(season)
      @the_bear ||= {}
      @the_bear[season] ||= Title.find_by(kind: :series, tmdb_id: 136315, season: season) ||
        importer.import_season(136315, season)
    end

    def baby_reindeer
      @baby_reindeer ||= Title.find_by(kind: :series, tmdb_id: 241259, season: 1) ||
        importer.import_season(241259, 1)
    end

    # The rest are entered by hand, the way titles were before TMDB, so they offer "Find on TMDB".
    def paddington_2
      @paddington_2 ||= hand_entered_movie("Paddington 2", Date.new(2018, 1, 12))
    end

    def grand_budapest
      @grand_budapest ||= hand_entered_movie("The Grand Budapest Hotel", Date.new(2014, 3, 28))
    end

    # A made-up show whose episodes haven't aired yet, so it gets the "upcoming" badge.
    def stargazers
      @stargazers ||= Title.find_by(kind: :series, tmdb_id: nil, name: "Backyard Stargazers", season: 1) ||
        Title.create!(kind: :series, name: "Backyard Stargazers", season: 1, network: "Sample TV",
          overview: "Amateur astronomers chase one clear night a week. (Sample data.)",
          episodes: Array.new(6) { |index|
            Episode.new(number: index + 1, available_on: Date.current + 2.weeks + index.weeks)
          })
    end

    def hand_entered_movie(name, released_on)
      Title.find_by(kind: :movie, tmdb_id: nil, name: name) ||
        Title.create!(kind: :movie, name: name, episodes: [ Episode.new(number: 1, available_on: released_on) ])
    end
end
