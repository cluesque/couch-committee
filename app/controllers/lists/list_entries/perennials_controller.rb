# Marking an entry perennial, so it comes back to the list about a year after it's watched, or
# stopping that. A removed entry is done with, so it can't be either.
class Lists::ListEntries::PerennialsController < ApplicationController
  before_action :set_list_entry

  def create
    @list_entry.update!(perennial: true)
    redirect_to [ @list, @list_entry ], notice: "#{@list_entry.title.full_name} will come back to #{@list.name} every year."
  end

  def destroy
    @list_entry.update!(perennial: false)
    redirect_to [ @list, @list_entry ], status: :see_other,
      notice: "#{@list_entry.title.full_name} won't come back to #{@list.name} on its own."
  end

  private
    def set_list_entry
      @list = Current.user.lists.find(params[:list_id])
      @list_entry = @list.list_entries.where.not(state: :cancelled).find(params[:list_entry_id])
    end
end
