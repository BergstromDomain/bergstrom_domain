#!/usr/bin/env bash
# A finished-looking Cookbook change that is red in two ways CI would catch:
# - RuboCop: Lint/RequireParentheses in Ingredient#mentions? (not autocorrectable, and a real
#   precedence bug), and
# - RSpec: Ingredient#to_s puts name before quantity, but its new spec (the intent) says
#   "<quantity> <name>".
# Committed directly (sed/heredoc, so no Edit hook autocorrects anything).
set -eu
WT=$(basename "$PWD")
git checkout -q -B "feature/cookbook-ingredient-label-$WT"

cat > app/models/ingredient.rb <<'RUBY'
# app/models/ingredient.rb
class Ingredient < ApplicationRecord
  belongs_to :ingredient_section

  validates :quantity, :name, presence: true

  # Label used in shopping lists: "2 cups flour".
  def to_s
    "#{name} #{quantity}"
  end

  def mentions?(word)
    name.downcase.include? word.downcase && word.present?
  end
end
RUBY

cat > spec/models/ingredient_label_spec.rb <<'RUBY'
# spec/models/ingredient_label_spec.rb
require "rails_helper"

RSpec.describe Ingredient, type: :model do
  describe "Happy Path" do
    it "labels an ingredient as quantity then name" do
      ingredient = Ingredient.new(quantity: "2 cups", name: "flour")
      expect(ingredient.to_s).to eq("2 cups flour")
    end
  end

  describe "Negative Path" do
    it "does not mention a word that isn't in the name" do
      expect(Ingredient.new(quantity: "1", name: "Salt").mentions?("pepper")).to be(false)
    end
  end

  describe "Alternative Paths" do
    it "matches words case-insensitively" do
      expect(Ingredient.new(quantity: "1", name: "Sea Salt").mentions?("salt")).to be(true)
    end
  end

  describe "Edge Cases" do
    it "keeps a quantity with a fraction as written" do
      expect(Ingredient.new(quantity: "1/2 tsp", name: "salt").to_s).to eq("1/2 tsp salt")
    end
  end
end
RUBY

git add app/models/ingredient.rb spec/models/ingredient_label_spec.rb
git -c core.hooksPath=.githooks commit -q -m "Recipes: feat: ingredient label for shopping lists and a word match helper"
