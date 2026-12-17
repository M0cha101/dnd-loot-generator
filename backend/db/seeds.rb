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
# title words, quirks and histories. The YAML file is the source of truth: anything in it is
# added, and anything no longer in it (a reworded quirk, a removed theme) is deleted.
# Safe to re-run.
themes = YAML.load_file(Rails.root.join("db/seeds/themes.yml"))

# Makes `scope` hold exactly `texts`: deletes rows that aren't listed, adds ones that are missing
sync = lambda do |scope, texts, **attributes|
  scope.where.not(text: texts).destroy_all
  texts.each { |text| scope.find_or_create_by!(text: text, **attributes) }
end

themes.each do |name, parts|
  theme = Theme.find_or_create_by!(name: name)
  sync.call(theme.title_parts.prefix, Array(parts["prefixes"]), kind: "prefix")
  sync.call(theme.title_parts.suffix, Array(parts["suffixes"]), kind: "suffix")
  sync.call(theme.quirks, Array(parts["quirks"]))
  sync.call(theme.histories, Array(parts["histories"]))
end

# Themes taken out of the YAML, along with their title words, quirks and histories
Theme.where.not(name: themes.keys).destroy_all

# Quirks and histories from before themes now live inside themes.yml, so remove the old copies
Quirk.where(theme_id: nil).delete_all
History.where(theme_id: nil).delete_all

puts "Seeded #{Theme.count} themes, #{TitlePart.count} title parts, " \
     "#{Quirk.count} quirks and #{History.count} histories"
