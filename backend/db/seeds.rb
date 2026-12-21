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

# Library items the generator skips, from db/seeds/non_generatable.yml. The file is the source of
# truth: listed items are turned off, and everything else is turned (back) on. Safe to re-run.
non_generatable = YAML.load_file(Rails.root.join("db/seeds/non_generatable.yml"))
unknown = non_generatable - BaseItem.where(name: non_generatable).pluck(:name)
warn "non_generatable.yml names items that aren't in the library: #{unknown.join(', ')}" if unknown.any?
BaseItem.where(name: non_generatable).update_all(generatable: false)
BaseItem.where.not(name: non_generatable).update_all(generatable: true)
puts "#{BaseItem.where(generatable: false).count} base items are left out of generation"

# Subcategories for every category, from db/seeds/subcategories.yml. Everything is checked first,
# so a mistake can't half-apply the file. Then every subcategory is cleared and the file's are set,
# so a name moved or removed there is moved or cleared here too. Safe to re-run.
subcategories = Subcategories.all
Subcategories.check!(subcategories)

categories_by_key = BaseItem::CATEGORY_KEYS.invert # "weapon" => "weapons"
subcategories.each do |category_key, groups|
  groups.each do |subcategory, names|
    misplaced = BaseItem.where(name: names).where.not(category: categories_by_key[category_key]).pluck(:name, :category)
    next if misplaced.empty?

    raise "subcategories.yml: listed under #{category_key} (#{subcategory}), but they're not: " +
          misplaced.map { |name, category| "#{name} (#{category})" }.join(", ")
  end
end

BaseItem.update_all(subcategory: nil)
subcategories.each do |category_key, groups|
  groups.each do |subcategory, names|
    unknown = names - BaseItem.where(name: names).pluck(:name)
    warn "subcategories.yml (#{category_key} #{subcategory}) names items that aren't in the library: #{unknown.join(', ')}" if unknown.any?
    BaseItem.where(name: names).update_all(subcategory: subcategory)
  end
end

BaseItem.where.not(subcategory: nil).group(:category, :subcategory).count
        .group_by { |(category, _), _| category }.sort.each do |category, counts|
  puts "Subcategories for #{category}: " + counts.map { |(_, subcategory), n| "#{subcategory} #{n}" }.sort.join(", ")
end
puts "#{BaseItem.where(subcategory: nil).count} base items have no subcategory"

# Themes for Classic generation, from db/seeds/themes.yml. Each theme brings its own
# title words and effects, grouped by what they apply to. The YAML file is the source of truth:
# anything in it is added, and anything no longer in it (a reworded effect, a removed theme) is
# deleted. Safe to re-run.
themes = YAML.load_file(Rails.root.join("db/seeds/themes.yml"))

# Check every theme's effects keys before changing anything, so a typo can't half-apply the file
themes.each do |name, parts|
  effects = parts["effects"] || {}
  raise "themes.yml: #{name}'s effects must be grouped by applies_to (e.g. any: [...])" unless effects.is_a?(Hash)

  unknown = effects.keys - Effect.applies_to_values
  next if unknown.empty?

  raise "themes.yml: #{name} has unknown effects key(s): #{unknown.join(', ')}. " \
        "Allowed: #{Effect.applies_to_values.join(', ')} (subcategory keys come from subcategories.yml)"
end

# Makes `scope` hold exactly `texts`: deletes rows that aren't listed, adds ones that are missing
sync = lambda do |scope, texts, **attributes|
  scope.where.not(text: texts).destroy_all
  texts.each { |text| scope.find_or_create_by!(text: text, **attributes) }
end

themes.each do |name, parts|
  theme = Theme.find_or_create_by!(name: name)
  sync.call(theme.title_parts.prefix, Array(parts["prefixes"]), kind: "prefix")
  sync.call(theme.title_parts.suffix, Array(parts["suffixes"]), kind: "suffix")

  effects = parts["effects"] || {}
  theme.effects.where.not(applies_to: effects.keys).destroy_all # groups taken out of the file
  effects.each do |applies_to, texts|
    sync.call(theme.effects.where(applies_to: applies_to), Array(texts), applies_to: applies_to)
  end
end

# Themes taken out of the YAML, along with their title words and effects
Theme.where.not(name: themes.keys).destroy_all

# Quirks from before themes (now effects with no theme) aren't used anymore
Effect.where(theme_id: nil).delete_all

puts "Seeded #{Theme.count} themes, #{TitlePart.count} title parts and #{Effect.count} effects"
puts "No effects yet, so Generate will say there's no loot to roll. Add some in db/seeds/themes.yml." if Effect.none?
