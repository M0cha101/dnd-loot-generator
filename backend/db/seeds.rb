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

# Themes for Classic generation, from db/seeds/themes.yml. Each theme brings its own
# title words, quirks and histories. find_or_create_by! skips rows that already exist,
# so this is safe to re-run.
YAML.load_file(Rails.root.join("db/seeds/themes.yml")).each do |name, parts|
  theme = Theme.find_or_create_by!(name: name)
  Array(parts["prefixes"]).each { |text| theme.title_parts.find_or_create_by!(kind: "prefix", text: text) }
  Array(parts["suffixes"]).each { |text| theme.title_parts.find_or_create_by!(kind: "suffix", text: text) }
  Array(parts["quirks"]).each { |text| theme.quirks.find_or_create_by!(text: text) }
  Array(parts["histories"]).each { |text| theme.histories.find_or_create_by!(text: text) }
end

# Quirks and histories from before themes now live inside themes.yml, so remove the old copies
Quirk.where(theme_id: nil).delete_all
History.where(theme_id: nil).delete_all

puts "Seeded #{Theme.count} themes, #{TitlePart.count} title parts, " \
     "#{Quirk.count} quirks and #{History.count} histories"
