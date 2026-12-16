namespace :gemini do
  desc "Send one prompt to Gemini and print the reply"
  task :try, [:prompt] => :environment do |_, args|
    prompt = args[:prompt].presence || "Invent one D&D magic item. Give it a name, a quirk and a short history."
    puts GeminiClient.new.generate(prompt)
  end

  desc "Generate items with AiItemGenerator and print them"
  task :items, [:theme] => :environment do |_, args|
    items = AiItemGenerator.new.call(theme: args[:theme])
    puts JSON.pretty_generate(items)
    puts "(#{items.size} items)"
  end
end
