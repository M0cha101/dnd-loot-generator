require "test_helper"

class AiItemGeneratorTest < ActiveSupport::TestCase
  # Stands in for GeminiClient: records what it was asked and returns a canned reply
  class FakeClient
    attr_reader :prompt, :schema

    def initialize(reply)
      @reply = reply
    end

    def generate_json(prompt, schema:)
      @prompt = prompt
      @schema = schema
      @reply
    end
  end

  def item(name: "Drowned Compass", item_type: "Wondrous Item", quirk: "always points toward shipwrecks",
           history: "Recovered from a sunken admiral")
    { "name" => name, "item_type" => item_type, "quirk" => quirk, "history" => history }
  end

  test "shapes Gemini's items like classic items, with source ai" do
    client = FakeClient.new("items" => [item])

    items = AiItemGenerator.new(client: client).call(count: 1)

    assert_equal [{
      name: "Drowned Compass",
      item_type: "Wondrous Item",
      description: "Always points toward shipwrecks. Recovered from a sunken admiral.",
      source: "ai"
    }], items
  end

  test "asks for exactly `count` items and passes the theme along" do
    client = FakeClient.new("items" => [item] * 3)

    AiItemGenerator.new(client: client).call(count: 3, theme: "nautical")

    items_schema = client.schema.dig(:properties, :items)
    assert_equal 3, items_schema[:minItems]
    assert_equal 3, items_schema[:maxItems]
    assert_includes client.prompt, "Invent 3"
    assert_includes client.prompt, "nautical"
  end

  test "adds a few random inspiration objects to the prompt" do
    client = FakeClient.new("items" => [item])

    AiItemGenerator.new(client: client).call(count: 1)

    used = AiItemGenerator.inspiration_list.select { |thing| client.prompt.include?(thing) }
    assert_operator used.size, :>=, AiItemGenerator::INSPIRATION_COUNT
  end

  test "lets Gemini choose any item type" do
    client = FakeClient.new("items" => [item(item_type: "Game")])

    items = AiItemGenerator.new(client: client).call(count: 1)

    assert_nil client.schema.dig(:properties, :items, :items, :properties, :item_type, :enum)
    assert_equal "Game", items.first[:item_type]
  end

  test "skips items with a blank field and defaults a missing type" do
    client = FakeClient.new("items" => [item(name: " "), item(item_type: ""), item(quirk: nil)])

    items = AiItemGenerator.new(client: client).call(count: 3)

    assert_equal 1, items.size
    assert_equal "Wondrous Item", items.first[:item_type]
  end

  test "never returns more than `count` items" do
    client = FakeClient.new("items" => [item] * 10)
    assert_equal 8, AiItemGenerator.new(client: client).call.size
  end

  test "raises when there are no usable items" do
    client = FakeClient.new("items" => [])
    assert_raises(GeminiClient::Error) { AiItemGenerator.new(client: client).call }
  end
end
