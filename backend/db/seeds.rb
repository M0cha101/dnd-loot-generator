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

# Themes for Classic generation, one file per theme in db/seeds/themes/ (see the README there).
# Each theme has effects grouped by what they apply to, and each effect brings its own prefix
# and/or suffix for the item's name. The files together are the source of truth: anything in them
# is added or updated, and anything no longer in them (a reworded effect, a deleted theme file) is
# deleted. Safe to re-run.
EFFECT_FIELDS = %w[text prefix suffix].freeze
theme_files = Dir[Rails.root.join("db/seeds/themes/*.yml")].sort
# With no files at all every theme would be deleted, which is much more likely a mistake
raise "No theme files found in db/seeds/themes/, so no themes or effects were changed" if theme_files.empty?

# Check every file before changing anything, so a mistake can't half-apply them.
# Every problem is listed at once, so they can all be fixed in one go.
problems = []
themes = {}     # theme name => { "effects" => { applies_to => [effect, ...] } }
file_for = {}   # theme name => its file name, for error messages
theme_files.each do |path|
  file = File.basename(path)
  contents = YAML.load_file(path)
  unless contents.is_a?(Hash)
    problems << "#{file}: should start with the theme's name, like Silly:"
    next
  end

  contents.each do |name, parts|
    if file_for[name]
      problems << "#{file}: #{name} is already in #{file_for[name]}"
      next
    end
    file_for[name] = file
    themes[name] = parts || {} # a theme with nothing under it has no effects yet
  end
end

themes.each do |name, parts|
  file = file_for[name]
  effects = parts["effects"] || {}
  unless parts.is_a?(Hash) && effects.is_a?(Hash)
    problems << "#{file}: #{name}'s effects must be grouped by applies_to (e.g. any: [...])"
    next
  end

  unknown = effects.keys - Effect.applies_to_values
  if unknown.any?
    problems << "#{file}: #{name} has unknown effects key(s) #{unknown.join(', ')} (see db/seeds/themes/README.md for the allowed keys)"
  end

  effects.each do |applies_to, entries|
    Array(entries).each do |entry|
      where = "#{file}: #{name} / #{applies_to}"
      unless entry.is_a?(Hash)
        problems << "#{where}: each effect needs text and a prefix or suffix, not just #{entry.inspect}"
        next
      end

      text = entry["text"].to_s.strip
      extra = entry.keys - EFFECT_FIELDS
      problems << "#{where}: an effect is missing its text (#{entry.inspect})" if text.empty?
      problems << "#{where}: \"#{text}\" needs a prefix or a suffix" if entry["prefix"].blank? && entry["suffix"].blank?
      problems << "#{where}: \"#{text}\" has unknown field(s) #{extra.join(', ')} (use text, prefix, suffix)" if extra.any?
    end
  end
end
raise "db/seeds/themes/ has #{problems.size} problem(s), so no themes or effects were changed (the steps above still ran):\n  " + problems.join("\n  ") if problems.any?

themes.each do |name, parts|
  theme = Theme.find_or_create_by!(name: name)
  effects = parts["effects"] || {} # a missing effects key, or a key with no value, means none
  wanted = effects.flat_map do |applies_to, entries|
    Array(entries).map do |entry|
      { applies_to: applies_to, text: entry["text"].strip,
        prefix: entry["prefix"].presence&.strip, suffix: entry["suffix"].presence&.strip }
    end
  end

  # Delete effects no longer in the file (matched on applies_to + text), then add or update the rest.
  # Keeping matched rows keeps their last_used_at, so least-recently-used picking carries on.
  keep = wanted.map { |effect| effect.values_at(:applies_to, :text) }
  theme.effects.reject { |effect| keep.include?([ effect.applies_to, effect.text ]) }.each(&:destroy)
  wanted.each do |attributes|
    theme.effects.find_or_initialize_by(applies_to: attributes[:applies_to], text: attributes[:text])
         .update!(prefix: attributes[:prefix], suffix: attributes[:suffix])
  end
end

# Themes whose file was deleted, along with their effects
Theme.where.not(name: themes.keys).destroy_all

# Quirks from before themes (now effects with no theme) aren't used anymore
Effect.where(theme_id: nil).delete_all

puts "Seeded #{Theme.count} themes and #{Effect.count} effects"
puts "No effects yet, so Generate will say there's no loot to roll. Add some in db/seeds/themes/." if Effect.none?
