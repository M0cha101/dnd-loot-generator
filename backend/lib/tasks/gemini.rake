namespace :gemini do
  desc "Send one prompt to Gemini and print the reply"
  task :try, [:prompt] => :environment do |_, args|
    prompt = args[:prompt].presence || "Invent one D&D magic item. Give it a name, a quirk and a short history."
    puts GeminiClient.new.generate(prompt)
  end
end
