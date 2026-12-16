# Turns a quirk and a history into one card description.
# Shared by ClassicItemGenerator and AiItemGenerator so both kinds of item read the same.
#
#   ItemDescription.build("smells like dirt", "Spent a century at the bottom of a lake")
#   # => "Smells like dirt. Spent a century at the bottom of a lake."
module ItemDescription
  module_function

  def build(*parts)
    parts.compact_blank.map { |text| sentence(text) }.join(" ").presence
  end

  # Capitalize the first letter and make sure it ends with punctuation
  def sentence(text)
    text = text.strip
    text = text[0].upcase + text[1..]
    text.match?(/[.!?]\z/) ? text : "#{text}."
  end
end
