require "net/http"

# Sends one prompt to Gemini and returns the text of its reply.
#
#   GeminiClient.new.generate("Invent one D&D magic item in two sentences.")
#   # => "The Lantern of the Lost Road is an iron lantern whose flame..."
#
# The API key comes from Rails credentials (bin/rails credentials:edit):
#   gemini:
#     api_key: ...
#     model: gemini-3.1-flash-lite   # optional
class GeminiClient
  URL = "https://generativelanguage.googleapis.com/v1beta/models/%s:generateContent"
  DEFAULT_MODEL = "gemini-3.1-flash-lite"

  # Every failure raises one of these, so callers can rescue GeminiClient::Error.
  # `status` is the HTTP status when Gemini answered with an error (429 = rate/quota limit, 503 = overloaded).
  class Error < StandardError
    attr_reader :status

    def initialize(message, status: nil)
      super(message)
      @status = status
    end
  end

  class NotConfigured < Error; end

  def initialize(api_key: Rails.application.credentials.dig(:gemini, :api_key),
                 model: Rails.application.credentials.dig(:gemini, :model) || DEFAULT_MODEL)
    raise NotConfigured, "Missing Gemini API key: add gemini.api_key with bin/rails credentials:edit" if api_key.blank?

    @api_key = api_key
    @model = model
  end

  # Plain text reply
  def generate(prompt)
    request(contents: contents_for(prompt))
  end

  # JSON reply that always matches `schema`, parsed into a Hash.
  # Gemini's structured output guarantees the shape: every required field is present.
  #
  #   GeminiClient.new.generate_json("Invent an item", schema: { type: "OBJECT", properties: {...} })
  #   # => { "name" => "...", ... }
  def generate_json(prompt, schema:)
    text = request(
      contents: contents_for(prompt),
      generationConfig: {
        responseMimeType: "application/json", # reply with JSON instead of prose
        responseSchema: schema                # ...in exactly this shape
      }
    )
    JSON.parse(text)
  rescue JSON::ParserError => e
    raise Error, "Gemini returned invalid JSON: #{e.message}"
  end

  private

  # One message ("contents") with one text part: the prompt
  def contents_for(prompt)
    [{ parts: [{ text: prompt }] }]
  end

  # Sends the request body and returns the reply text
  def request(body)
    uri = URI(format(URL, @model))
    response = Net::HTTP.post(uri, body.to_json,
      "Content-Type" => "application/json",
      "x-goog-api-key" => @api_key) # the key goes in a header, never in the URL

    data = JSON.parse(response.body)
    unless response.is_a?(Net::HTTPSuccess)
      raise Error.new("Gemini error #{response.code}: #{data.dig('error', 'message')}", status: response.code.to_i)
    end

    # The reply text is nested inside the first candidate answer
    data.dig("candidates", 0, "content", "parts", 0, "text")
  end
end
