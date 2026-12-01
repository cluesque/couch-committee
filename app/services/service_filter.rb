# Narrows a list's entries to what someone can watch on their own services ("My services"), in the
# way they choose: streaming only, streaming or renting, or any of those or buying (see
# Tmdb::WatchProviders::WAYS). Where to watch isn't stored, so each title is looked up (and
# cached), once per movie or show. Titles that aren't from TMDB can't be on anyone's services. Titles
# that aren't out yet stay, since no service has them yet and they'd otherwise drop out of sight.
class ServiceFilter
  # Nil when TMDB can't be reached, so the list can show everything rather than hide what it
  # couldn't check.
  def self.call(entries, provider_ids:, way:, client: Tmdb::Client.new)
    providers_by_title = {}

    entries.select do |entry|
      next true if entry.upcoming?

      title = entry.title
      next false unless title.tmdb_id && (title.movie? || title.series?)

      key = [ title.kind, title.tmdb_id ]
      providers = providers_by_title.fetch(key) { providers_by_title[key] = Tmdb::WatchProviders.for(title, client: client) }
      return if providers.nil?

      providers.on?(provider_ids, way: way)
    end
  end
end
