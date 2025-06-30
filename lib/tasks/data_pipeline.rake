namespace :data do
  desc "Analyzes raw recipes and generates helper files for seeding"
  task analyze: :environment do
    require_relative "../ingredient_processor"
    IngredientProcessor.new.analyze!
  end

  desc "Clears and seeds the database using pre-analyzed ingredient files"
  task seed: :environment do
    require_relative "../ingredient_processor"
    IngredientProcessor.new.seed!
  end

  desc "Runs the full data pipeline: analyzes raw data then seeds the database"
  task process_all: [ "data:analyze", "data:seed" ]
end
