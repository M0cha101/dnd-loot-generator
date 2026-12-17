# Builds a Classic item's title from its plain name and a theme's title words.
# Shapes, picked at random:
#   about 45%  name + suffix           "Tinker's Tools of Despair"
#   about 35%  prefix + name           "Smouldering Lantern"
#   about 20%  prefix + name + suffix  "Weeping Longsword of the Last Goodbye"
# A name that already has "of" in it ("Potion of Healing") only takes a prefix,
# so it never ends up as "Potion of Healing of Despair".
#
#   ItemTitle.build("Lantern", prefix: "Weeping", suffix: "of Lost Hope", shape: :both)
#   # => "Weeping Lantern of Lost Hope"
module ItemTitle
  module_function

  SHAPE_WEIGHTS = { suffix: 45, prefix: 35, both: 20 }.freeze

  # `shape` picks the shape instead of chance (for tests); `random` is the dice to roll
  def build(name, prefix: nil, suffix: nil, shape: nil, random: Random)
    suffix = nil if name.match?(/\bof\b/i)
    shape ||= pick_shape(random)

    use_prefix = prefix.present? && (shape != :suffix || suffix.blank?)
    use_suffix = suffix.present? && (shape != :prefix || prefix.blank?)

    [ (prefix if use_prefix), name, (suffix if use_suffix) ].compact.join(" ")
  end

  def pick_shape(random)
    roll = random.rand(SHAPE_WEIGHTS.values.sum)
    SHAPE_WEIGHTS.each do |shape, weight|
      return shape if roll < weight

      roll -= weight
    end
  end
end
