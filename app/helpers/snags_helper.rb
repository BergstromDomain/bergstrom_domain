# app/helpers/snags_helper.rb
module SnagsHelper
  SORT_LABELS = { "number" => "#", "status" => "Status", "priority" => "Priority", "app" => "App",
                  "reported" => "Reported" }.freeze

  # A column heading on All Snags that sorts by it, keeping the filters (as Filter Blog Posts'
  # filter_sort_link): the first click sorts ascending, the next one descending.
  def snag_sort_link(column)
    next_direction = (@sort == column && @direction == "asc") ? "desc" : "asc"
    # Re-sorting starts again at page 1.
    query = request.query_parameters.except("page").merge("sort" => column, "direction" => next_direction)
    arrow = @sort == column ? (@direction == "asc" ? " ▲" : " ▼") : ""

    link_to "#{SORT_LABELS.fetch(column)}#{arrow}", snag_snags_path(query), data: { testid: "sort-#{column}" }
  end

  def snag_status_filter_options
    [ [ "Open", "" ], [ "All Statuses", "all" ] ] +
      Snag.statuses.keys.map { |status| [ Snag.new(status: status).status_label, status ] }
  end

  # The count line above All Snags and My Snags (Snag #115): "6 open snags", "3 snags matching these
  # filters", "2 snags", or over more than one page "Showing 26–30 of 30 open snags".
  def snag_count_text(pagy, list:)
    noun = pagy.count == 1 ? "snag" : "snags"
    what = case list
    when :open     then "open #{noun}"
    when :filtered then "#{noun} matching these filters"
    else noun
    end
    pagy.last > 1 ? "Showing #{pagy.from}–#{pagy.to} of #{pagy.count} #{what}" : "#{pagy.count} #{what}"
  end
end
