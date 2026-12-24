# spec/models/app_catalog_spec.rb
require "rails_helper"

RSpec.describe AppCatalog do
  let(:valid_attributes) do
    { key: :recipes, brand: "Cookbook", path_helper: :cookbook_path,
      category: :personal, tagline: "Collect, cook, and share your favourite recipes." }
  end

  # 1) Happy Path ─────────────────────────────────────────────────────────────
  describe "Happy Path" do
    it "Lists the Personal apps in brand order" do
      expect(described_class.personal.map(&:brand)).to eq(%w[Chronicle Cookbook Docket Occasions Snag])
    end

    it "Lists Dossier as the only Professional app" do
      expect(described_class.professional.map(&:brand)).to eq(%w[Dossier])
    end

    it "Gives every app a one-sentence tag line" do
      described_class.all.each do |app|
        expect(app.tagline).to match(/\A[A-Z][^.]*\.\z/), "#{app.brand}: #{app.tagline.inspect}"
      end
    end

    it "Builds an app from strings as well as symbols, keeping key and category as symbols" do
      app = AppCatalog::App.new(**valid_attributes, key: "recipes", category: "personal")
      expect(app).to have_attributes(key: :recipes, brand: "Cookbook", category: :personal)
    end
  end

  # 2) Negative Path ──────────────────────────────────────────────────────────
  describe "Negative Path" do
    it "Refuses an app with an unknown category" do
      expect { AppCatalog::App.new(**valid_attributes, category: :hobby) }
        .to raise_error(ArgumentError, /hobby/)
    end

    it "Refuses an app without a tag line" do
      expect { AppCatalog::App.new(**valid_attributes, tagline: "") }.to raise_error(ArgumentError, /tag line/)
      expect { AppCatalog::App.new(**valid_attributes, tagline: nil) }.to raise_error(ArgumentError, /tag line/)
    end

    it "Refuses an app whose key isn't an AppPermission app name" do
      expect { AppCatalog::App.new(**valid_attributes, key: :photo_album) }
        .to raise_error(ArgumentError, /photo_album/)
    end

    it "Raises for an unknown key on fetch" do
      expect { described_class.fetch(:gallery) }.to raise_error(KeyError)
    end
  end

  # 3) Alternative Paths ──────────────────────────────────────────────────────
  describe "Alternative Paths" do
    it "Accepts the key as a string" do
      expect(described_class.fetch("dossier").brand).to eq("Dossier")
    end

    it "Lists all apps in brand order" do
      expect(described_class.all.map(&:brand)).to eq(%w[Chronicle Cookbook Docket Dossier Occasions Snag])
    end
  end

  # 4) Edge Cases ─────────────────────────────────────────────────────────────
  describe "Edge Cases" do
    it "Gives every catalogued app a path helper that is a real route" do
      helpers = Rails.application.routes.url_helpers
      described_class.all.each do |app|
        expect(helpers.public_send(app.path_helper)).to start_with("/")
      end
    end

    it "Has unique keys and brands" do
      expect(described_class.all.map(&:key)).to eq(described_class.all.map(&:key).uniq)
      expect(described_class.all.map(&:brand)).to eq(described_class.all.map(&:brand).uniq)
    end

    it "Lists every app exactly once across the two categories" do
      both = described_class.personal + described_class.professional
      expect(both).to match_array(described_class.all)
    end
  end
end
