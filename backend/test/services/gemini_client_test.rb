require "test_helper"
require "minitest/mock"

class GeminiClientTest < ActiveSupport::TestCase
  # A stand-in for a Net::HTTP response, so tests never call the real API
  FakeResponse = Struct.new(:code, :body, :success) do
    def is_a?(klass)
      klass == Net::HTTPSuccess ? success : super
    end
  end

  setup do
    @client = GeminiClient.new(api_key: "test-key", model: "test-model")
  end

  test "returns the text of Gemini's reply" do
    body = { candidates: [{ content: { parts: [{ text: "A humming lantern." }] } }] }.to_json

    Net::HTTP.stub(:post, FakeResponse.new("200", body, true)) do
      assert_equal "A humming lantern.", @client.generate("Invent an item")
    end
  end

  test "sends the prompt, the model in the URL, and the key in a header" do
    sent = nil
    fake_post = ->(uri, json, headers) do
      sent = { uri: uri, json: JSON.parse(json), headers: headers }
      FakeResponse.new("200", { candidates: [] }.to_json, true)
    end

    Net::HTTP.stub(:post, fake_post) { @client.generate("Invent an item") }

    assert_includes sent[:uri].to_s, "/models/test-model:generateContent"
    assert_equal "Invent an item", sent[:json].dig("contents", 0, "parts", 0, "text")
    assert_equal "test-key", sent[:headers]["x-goog-api-key"]
  end

  test "raises with Gemini's message when the request fails" do
    body = { error: { code: 429, message: "Quota exceeded" } }.to_json

    Net::HTTP.stub(:post, FakeResponse.new("429", body, false)) do
      error = assert_raises(GeminiClient::Error) { @client.generate("Invent an item") }
      assert_equal "Gemini error 429: Quota exceeded", error.message
      assert_equal 429, error.status
    end
  end

  test "raises a clear error when there is no API key" do
    error = assert_raises(GeminiClient::NotConfigured) { GeminiClient.new(api_key: nil) }
    assert_match "Missing Gemini API key", error.message
  end

  test "generate_json sends the schema and parses the JSON reply" do
    schema = { type: "OBJECT", properties: { name: { type: "STRING" } }, required: ["name"] }
    reply = { candidates: [{ content: { parts: [{ text: '{"name":"Humming Lantern"}' }] } }] }.to_json
    sent = nil
    fake_post = ->(_uri, json, _headers) do
      sent = JSON.parse(json)
      FakeResponse.new("200", reply, true)
    end

    result = Net::HTTP.stub(:post, fake_post) { @client.generate_json("Invent an item", schema: schema) }

    assert_equal({ "name" => "Humming Lantern" }, result)
    assert_equal "application/json", sent.dig("generationConfig", "responseMimeType")
    assert_equal ["name"], sent.dig("generationConfig", "responseSchema", "required")
  end

  test "generate_json raises when the reply isn't JSON" do
    reply = { candidates: [{ content: { parts: [{ text: "not json" }] } }] }.to_json

    Net::HTTP.stub(:post, FakeResponse.new("200", reply, true)) do
      error = assert_raises(GeminiClient::Error) { @client.generate_json("Invent an item", schema: {}) }
      assert_match "invalid JSON", error.message
    end
  end
end
