# spec/assets/theme_tokens_spec.rb
require "rails_helper"

# The two themes live in app/assets/stylesheets/application.css: Personal
# (light) in :root, Professional (dark) in [data-theme="professional"] inside
# @media screen, so printing always uses the light values. These specs read
# the file itself (no browser): every colour is a token, both themes set every
# colour token, and each text/background pair is readable (WCAG AA, 4.5:1).
module ThemeTokensSpec
  THEME_CSS_PATH = Rails.root.join("app/assets/stylesheets/application.css")
  PROFESSIONAL_SELECTOR = '[data-theme="professional"]'

  # Colours written as values outside the token blocks, on purpose.
  ALLOWED_LITERAL_SELECTORS = [
    ".organisation-logo",     # logos need a white background on either theme
    ".like-face--",           # reaction faces: the faces' own colours
    ".like-face-bg--",
    ".like-clear-icon",
    "::backdrop"              # dialog backdrops dim the page in both themes
  ].freeze

  # Colour tokens only the Personal pages use (System Admin's user status badges).
  PERSONAL_ONLY_TOKENS = %w[
    --color-pending --color-pending-bg --color-active --color-active-bg
    --color-suspended --color-suspended-bg
  ].freeze

  # [foreground, background] pairs that must reach 4.5:1 in both themes.
  CONTRAST_PAIRS = [
    %w[--color-text-primary --color-bg],
    %w[--color-text-secondary --color-bg],
    %w[--color-text-primary --color-surface],
    %w[--color-text-secondary --color-surface],
    %w[--color-text-secondary --color-surface-raised],   # table headers (.data-table th on thead)
    %w[--color-accent --color-bg],
    %w[--color-accent --color-surface],
    %w[--color-primary-text --color-primary],
    %w[--color-primary-text --color-primary-dark],           # primary button on hover
    %w[--color-accent --color-surface-raised],
    %w[--color-btn-secondary-text --color-btn-secondary-bg],
    %w[--color-btn-secondary-text --color-btn-secondary-hover],
    %w[--color-btn-danger-text --color-btn-danger-bg],
    %w[--color-btn-danger-text --color-btn-danger-hover],
    %w[--color-danger --color-surface],
    %w[--color-leftnav-text --color-leftnav-bg],
    %w[--color-leftnav-heading --color-leftnav-bg],
    %w[--color-leftnav-active-text --color-leftnav-active-bg],
    %w[--color-nav-text --color-nav-bg],
    %w[--color-nav-text-muted --color-nav-bg],
    %w[--color-footer-text --color-footer-bg]
  ].freeze
end

RSpec.describe "Theme tokens" do
  let(:css) { File.read(ThemeTokensSpec::THEME_CSS_PATH).gsub(%r{/\*.*?\*/}m, "") }

  # Top-level rules as [selector, body], with @media blocks as [query, body].
  def rules(text)
    out = []
    i = 0
    while (open = text.index("{", i))
      selector = text[i...open].strip
      depth = 1
      j = open + 1
      while depth.positive?
        raise "unbalanced braces after #{selector[0, 60]}" if j >= text.length

        depth += 1 if text[j] == "{"
        depth -= 1 if text[j] == "}"
        j += 1
      end
      out << [ selector, text[(open + 1)...(j - 1)] ]
      i = j
    end
    out
  end

  def declarations(body)
    body.scan(/(--[\w-]+)\s*:\s*([^;]+);/).to_h { |name, value| [ name, value.strip ] }
  end

  def root_tokens
    rules(css).select { |sel, _| sel == ":root" }.map { |_, body| declarations(body) }.reduce({}, :merge)
  end

  def professional_block
    screen = rules(css).find { |sel, body| sel == "@media screen" && body.include?(ThemeTokensSpec::PROFESSIONAL_SELECTOR) }
    screen && rules(screen.last).find { |sel, _| sel == ThemeTokensSpec::PROFESSIONAL_SELECTOR }&.last
  end

  def professional_tokens
    root_tokens.merge(declarations(professional_block.to_s))
  end

  def resolve(tokens, name, seen = [])
    value = tokens.fetch(name) { raise "#{name} is not defined" }
    raise "#{name} refers to itself" if seen.include?(name)

    ref = value[/\Avar\((--[\w-]+)\)\z/, 1]
    ref ? resolve(tokens, ref, seen + [ name ]) : value
  end

  def luminance(hex)
    hex = hex.delete("#")
    hex = hex.chars.map { |c| c * 2 }.join if hex.length == 3
    channels = hex.scan(/../).first(3).map { |c| c.to_i(16) / 255.0 }
    r, g, b = channels.map { |c| c <= 0.03928 ? c / 12.92 : ((c + 0.055) / 1.055)**2.4 }
    (0.2126 * r) + (0.7152 * g) + (0.0722 * b)
  end

  def contrast(foreground, background)
    light, dark = [ luminance(foreground), luminance(background) ].minmax.reverse
    (light + 0.05) / (dark + 0.05)
  end

  def colour_tokens(tokens)
    tokens.keys.select { |name| name.start_with?("--color-") }
  end

  # 1) Happy Path ─────────────────────────────────────────────────────────────
  describe "Happy Path" do
    { "Personal" => :root_tokens, "Professional" => :professional_tokens }.each do |theme, tokens_method|
      it "Gives the #{theme} theme readable text and buttons" do
        tokens = send(tokens_method)
        ThemeTokensSpec::CONTRAST_PAIRS.each do |foreground, background|
          fg = resolve(tokens, foreground)
          bg = resolve(tokens, background)
          expect(fg).to match(/\A#(\h{3}|\h{6})\z/), "#{theme} #{foreground} is #{fg}, not a solid colour"
          expect(bg).to match(/\A#(\h{3}|\h{6})\z/), "#{theme} #{background} is #{bg}, not a solid colour"
          expect(contrast(fg, bg)).to be >= 4.5,
            "#{theme}: #{foreground} #{fg} on #{background} #{bg} is #{contrast(fg, bg).round(2)}:1"
        end
      end
    end

    it "Gives the two themes different page backgrounds" do
      expect(resolve(professional_tokens, "--color-bg")).not_to eq(resolve(root_tokens, "--color-bg"))
    end
  end

  # 2) Negative Path ──────────────────────────────────────────────────────────
  describe "Negative Path" do
    it "Has no colour written as a value outside the token blocks" do
      offenders = []
      walk = lambda do |text|
        rules(text).each do |selector, body|
          next if selector == ":root" || selector == ThemeTokensSpec::PROFESSIONAL_SELECTOR
          next walk.call(body) if selector.start_with?("@media")
          next if ThemeTokensSpec::ALLOWED_LITERAL_SELECTORS.any? { |allowed| selector.include?(allowed) }

          body.scan(/([\w-]+)\s*:\s*([^;]+);/).each do |property, value|
            next if property.start_with?("--") || property == "white-space"

            literal = value.gsub(/var\([^)]*\)/, "")
            offenders << "#{selector} { #{property}: #{value.strip} }" if literal.match?(/#\h{3,8}\b|\brgba?\(|\bhsla?\(|\b(white|black)\b/)
          end
        end
      end
      walk.call(css)
      expect(offenders).to be_empty, "Colours outside the tokens:\n#{offenders.join("\n")}"
    end

    it "Uses no stylesheet variable that nothing defines" do
      # Set at run time by app/javascript/controllers/carousel_controller.js, not in the stylesheet.
      set_by_javascript = %w[--ring-angle --ring-radius]
      used    = css.scan(/var\((--[\w-]+)/).flatten.uniq
      # A definition follows "{", ";" or whitespace; BEM selectors such as ".btn--primary:hover" don't.
      defined = css.scan(/(?:^|[{;\s])(--[\w-]+)\s*:/).flatten.uniq
      undefined_vars = used - defined - set_by_javascript
      expect(undefined_vars).to be_empty, "Used but never defined: #{undefined_vars.join(', ')}"
    end

    it "Gives the Professional theme its own heading font and button shape" do
      professional = declarations(professional_block.to_s)
      %w[--font-family-heading --radius-button].each do |token|
        expect(professional).to have_key(token)
        expect(root_tokens).to have_key(token)
        expect(professional[token]).not_to eq(root_tokens[token]), "#{token} is the same as Personal's"
      end
    end

    it "Doesn't leave a colour token undefined in the Professional theme" do
      missing = colour_tokens(root_tokens) - ThemeTokensSpec::PERSONAL_ONLY_TOKENS - declarations(professional_block.to_s).keys
      expect(missing).to be_empty, "Not set for Professional: #{missing.join(', ')}"
    end
  end

  # 3) Alternative Paths ──────────────────────────────────────────────────────
  describe "Alternative Paths" do
    it "Prints in the light theme: the Professional values apply on screen only" do
      expect(professional_block).to be_present
      top_level = rules(css).map(&:first)
      expect(top_level).not_to include(ThemeTokensSpec::PROFESSIONAL_SELECTOR)
    end
  end

  # 4) Edge Cases ─────────────────────────────────────────────────────────────
  describe "Edge Cases" do
    it "Sets no token in the Professional theme that Personal doesn't have" do
      extra = declarations(professional_block.to_s).keys - root_tokens.keys
      expect(extra).to be_empty, "Only in Professional: #{extra.join(', ')}"
    end

    it "Resolves every colour token to a value in both themes" do
      { "Personal" => root_tokens, "Professional" => professional_tokens }.each do |theme, tokens|
        bad = colour_tokens(tokens).reject do |name|
          resolve(tokens, name).match?(/\A(#(\h{3}|\h{6}|\h{8})|rgba?\([^)]*\)|transparent)\z/)
        end
        expect(bad).to be_empty, "#{theme}: not a colour: #{bad.map { |n| "#{n} = #{resolve(tokens, n)}" }.join(', ')}"
      end
    end
  end
end
