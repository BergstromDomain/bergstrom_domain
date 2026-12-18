# spec/factories/snags.rb
FactoryBot.define do
  factory :snag do
    association :user
    summary { "The Save button does nothing" }
    description { "I clicked Save on a recipe and nothing happened." }
    app { "recipes" }
  end
end
