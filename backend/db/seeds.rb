# This file should ensure the existence of records required to run the application in every environment (production,
# development, test). The code here should be idempotent so that it can be executed at any point in every environment.
# The data can then be loaded with the bin/rails db:seed command (or created alongside the database with db:setup).
#
# Example:
#
#   ["Action", "Comedy", "Drama", "Horror"].each do |genre_name|
#     MovieGenre.find_or_create_by!(name: genre_name)
#   end

BaseItemImporter.new.call
puts "Seeded #{BaseItem.count} base items"

# Quirks and histories for Classic generation, from db/seeds/*.yml.
# find_or_create_by! skips any that are already in the table, so this is safe to re-run.
{ Quirk => "quirks.yml", History => "histories.yml" }.each do |model, file|
  YAML.load_file(Rails.root.join("db/seeds", file)).each do |text|
    model.find_or_create_by!(text: text)
  end
  puts "Seeded #{model.count} #{model.table_name}"
end
