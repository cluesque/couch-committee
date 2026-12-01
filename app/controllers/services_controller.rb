# "My services": everyone picks the streaming and rental services they use, from TMDB's list for
# the country, most popular first. Lists then show just what's on them (see ListsController#show).
class ServicesController < ApplicationController
  include ReturnTo

  # How many of the most popular services to show before "Show all". TMDB lists hundreds.
  POPULAR = 20

  def show
    @services = Tmdb::Services.all
    @selected_ids = Current.user.service_ids
  end

  def update
    Current.user.update_service_ids(Array(params[:service_ids]))
    redirect_to return_to_path || services_path, notice: "Saved your services."
  end
end
