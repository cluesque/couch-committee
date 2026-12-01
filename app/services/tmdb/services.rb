module Tmdb
  # Every streaming and rental service in the country, for people to pick theirs from ("My
  # services"). TMDB lists movie and TV services separately; this is both, most prominent first.
  # The list changes rarely, so it's cached for a day.
  class Services
    CACHE_FOR = 1.day

    # Nil when TMDB can't be reached.
    def self.all(client: Client.new, cache: Rails.cache, country: WatchProviders::COUNTRY)
      json = cache.fetch([ "tmdb-services", country ], expires_in: CACHE_FOR) do
        client.services("movie", country) + client.services("series", country)
      end

      json.sort_by { |service| [ service.dig("display_priorities", country) || service["display_priority"].to_i, service["provider_name"] ] }
        .uniq { |service| service["provider_id"] }
        .map { |service| WatchProviders::Provider.new(id: service["provider_id"], name: service["provider_name"], logo_path: service["logo_path"]) }
    rescue Error
      nil
    end
  end
end
