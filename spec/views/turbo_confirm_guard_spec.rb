# spec/views/turbo_confirm_guard_spec.rb
#
# turbo_confirm is read by Turbo only for forms and links Turbo handles itself, so a button that also
# says turbo: false never asks: Delete Account, Reject and Suspend acted on one click until group 13
# (BergstromDomain_Defect_Confirm_Skipped.md). This scans every view for a helper call (button_to,
# link_to, form_with, form_tag) or an HTML tag that has both.
require "rails_helper"

RSpec.describe "turbo_confirm with turbo: false in views" do
  def call_start = /\b(button_to|link_to|form_with|form_tag)\b|<(form|a|button)\b/
  def confirm = /turbo_confirm|data-turbo-confirm|"turbo-confirm"/
  def turbo_off = /\bturbo:\s*false\b|data-turbo=["']false["']|["']data-turbo["']\s*=>\s*false/

  # Each turbo_confirm, with the call it belongs to: from the line that starts the call to the line that
  # ends its opening tag (`%>` or `>`).
  def offences(source, path)
    lines = source.lines
    lines.each_index.filter_map do |i|
      next unless lines[i].match?(confirm)
      start = i.downto([ i - 15, 0 ].max).find { |j| lines[j].match?(call_start) } || i
      finish = (i...[ i + 15, lines.size ].min).find { |j| lines[j].match?(/%>|>\s*$/) } || i
      "#{path}:#{i + 1}" if lines[start..finish].join.match?(turbo_off)
    end
  end

  def view_files = Dir[Rails.root.join("app/views/**/*.erb")]

  # 1) Happy Path ─────────────────────────────────────────────────────────────
  describe "Happy Path" do
    it "Finds no view where turbo_confirm sits next to turbo: false" do
      found = view_files.flat_map { |path| offences(File.read(path), path.delete_prefix("#{Rails.root}/")) }
      expect(found).to be_empty, "these confirms never ask (Turbo skips turbo: false): #{found.join(', ')}"
    end
  end

  # 2) Negative Path ──────────────────────────────────────────────────────────
  describe "Negative Path" do
    it "Reports a button_to with both, as the three buttons were written" do
      source = <<~ERB
        <%= button_to settings_path,
              method: :delete,
              data: {
                turbo_confirm: "Are you sure?",
                turbo:         false
              } do %>
          Delete
        <% end %>
      ERB
      expect(offences(source, "x.html.erb")).to eq([ "x.html.erb:4" ])
    end

    it "Reports an HTML form with both attributes" do
      source = %(<form action="/x" method="post" data-turbo-confirm="Sure?" data-turbo="false">\n</form>\n)
      expect(offences(source, "x.html.erb")).to eq([ "x.html.erb:1" ])
    end
  end

  # 3) Alternative Paths ──────────────────────────────────────────────────────
  describe "Alternative Paths" do
    it "Doesn't report turbo: false on the next button after a confirm" do
      source = <<~ERB
        <%= button_to x_path, data: { turbo_confirm: "Sure?" } do %>Reject<% end %>
        <%= button_to y_path, data: { turbo: false } do %>Approve<% end %>
      ERB
      expect(offences(source, "x.html.erb")).to be_empty
    end
  end

  # 4) Edge Cases ─────────────────────────────────────────────────────────────
  describe "Edge Cases" do
    it "Has views with turbo_confirm to scan, so the scan can't pass on nothing" do
      expect(view_files.count { |path| File.read(path).match?(confirm) }).to be > 5
    end
  end
end
