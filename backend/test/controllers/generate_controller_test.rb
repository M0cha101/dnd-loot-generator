require "test_helper"
require "minitest/mock"

class GenerateControllerTest < ActionDispatch::IntegrationTest
  setup { sign_in_as users(:one) }

  test "POST /api/generate defaults to classic items" do
    post "/api/generate"

    assert_response :success
    body = response.parsed_body
    assert_equal "classic", body["mode"]
    assert_nil body["notice"]
    assert_equal 2, body["items"].size # 2 base item fixtures
    assert_equal %w[description item_type name source], body["items"].first.keys.sort
    assert_equal "classic", body["items"].first["source"]
  end

  test "ai mode falls back to classic with a notice when AI fails" do
    failing_ai = Object.new
    def failing_ai.call = raise(GeminiClient::Error.new("busy", status: 503))

    AiItemGenerator.stub(:new, failing_ai) do
      post "/api/generate", params: { mode: "ai" }, as: :json
    end

    assert_response :success
    body = response.parsed_body
    assert_equal "classic", body["mode"]
    assert_equal LootGenerator::FALLBACK_NOTICE, body["notice"]
    assert_equal "classic", body["items"].first["source"]
  end
end
