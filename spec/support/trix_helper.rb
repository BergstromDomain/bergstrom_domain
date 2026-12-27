# spec/support/trix_helper.rb
#
# Sets a Trix editor's content by driving Trix's own document API (editor.setSelectedRange +
# editor.insertString) via execute_script, rather than Capybara's `.set()`, which drives a contenteditable
# element through synthetic keystrokes (select-all, delete, type). That keystroke simulation proved
# unreliable when replacing a non-empty editor (editing an existing comment) in full-suite runs: `.set()`
# returned normally, focus was on the trix-editor and Trix was initialized, yet the editor still held the
# old text. Trix's API changes the document the way its own toolbar does, which fires the "trix-change"
# event that syncs the paired hidden input; the last line waits for that input to hold the text.
#
# Shared by the Snag, Chronicle and Cookbook comment and report specs (Snag #97: it was copied into five).
module TrixHelper
  def set_trix(selector, text)
    field = find(selector, visible: true, wait: 10)
    page.execute_script(<<~JS, field["id"], text)
      const editor = document.getElementById(arguments[0]).editor
      editor.setSelectedRange([0, editor.getDocument().toString().length])
      editor.insertString(arguments[1])
    JS
    expect(page).to have_field(field["input"], type: :hidden, with: /#{Regexp.escape(text)}/, wait: 10)
    # The whole document, not only a match: text added to the old content instead of replacing it fails here.
    expect(page.evaluate_script("document.getElementById(arguments[0]).editor.getDocument().toString()", field["id"]))
      .to eq("#{text}\n")
  end
end
