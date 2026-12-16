require "net/http"

# Sends one prompt to Gemini and returns the text of its reply.
#
#   GeminiClient.new.generate("Invent one D&D magic item in two sentences.")
#   # => "The Lantern of the Lost Road is an iron lantern whose flame..."
#
# The API key comes from Rails credentials (bin/rails credentials:edit):
#   gemini:
#     api_key: ...
#     model: gemini-3.5-flash-lite   # optional
class GeminiClient
  URL = "https://generativelanguage.googleapis.com/v1beta/models/%s:generateContent"
  DEFAULT_MODEL = "gemini-3.5-flash-lite"

  def initialize(api_key: Rails.application.credentials.dig(:gemini, :api_key),
                 model: Rails.application.credentials.dig(:gemini, :model) || DEFAULT_MODEL)
    raise "Missing Gemini API key: add gemini.api_key with bin/rails credentials:edit" if api_key.blank?

    @api_key = api_key
    @model = model
  end

  def generate(prompt)
    uri = URI(format(URL, @model))
    # One message ("contents") with one text part: the prompt
    body = { contents: [{ parts: [{ text: prompt }] }] }

    response = Net::HTTP.post(uri, body.to_json,
      "Content-Type" => "application/json",
      "x-goog-api-key" => @api_key) # the key goes in a header, never in the URL

    data = JSON.parse(response.body)
    raise "Gemini error #{response.code}: #{data.dig('error', 'message')}" unless response.is_a?(Net::HTTPSuccess)

    # The reply text is nested inside the first candidate answer
    data.dig("candidates", 0, "content", "parts", 0, "text")
  end
end
