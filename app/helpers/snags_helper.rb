# app/helpers/snags_helper.rb
module SnagsHelper
  SORT_LABELS = { "number" => "#", "status" => "Status", "priority" => "Priority", "app" => "App",
                  "reported" => "Reported" }.freeze

  # A column heading on All Snags that sorts by it, keeping the filters (as Filter Blog Posts'
  # filter_sort_link): the first click sorts ascending, the next one descending.
  def snag_sort_link(column)
    next_direction = (@sort == column && @direction == "asc") ? "desc" : "asc"
    query = request.query_parameters.merge("sort" => column, "direction" => next_direction)
    arrow = @sort == column ? (@direction == "asc" ? " ▲" : " ▼") : ""

    link_to "#{SORT_LABELS.fetch(column)}#{arrow}", snag_snags_path(query), data: { testid: "sort-#{column}" }
  end

  def snag_status_filter_options
    [ [ "Open", "" ], [ "All Statuses", "all" ] ] +
      Snag.statuses.keys.map { |status| [ Snag.new(status: status).status_label, status ] }
  end
end
