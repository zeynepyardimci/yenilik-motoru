# frozen_string_literal: true

require File.join(Dir.pwd, "test", "test_helper")
require "decision/decision_client"
require "decision/typesafe_client"
require "decision/openrouter_client"

class TestDecisionClient < Minitest::Test
  def test_default_provider_is_typesafe
    client = DecisionClient.from_env(env: { "JEV_API_KEY" => "fake-key" }, http_client: FakeHTTP.new)
    assert_instance_of TypeSafeClient, client
    assert_equal "typesafe", client.provider_name
    assert_equal "jev-latest", client.model
  end

  def test_openrouter_provider_selected_via_env
    env = {
      "DECISION_PROVIDER" => "openrouter",
      "OPENROUTER_API_KEY" => "fake-or-key",
      "DECISION_TIMEOUT" => "15"
    }
    client = DecisionClient.from_env(env: env, http_client: FakeHTTP.new)

    assert_instance_of OpenRouterClient, client
    assert_equal "openrouter", client.provider_name
    assert_equal "~typesafe/jev-latest", client.model
    assert_equal 15, client.timeout
  end

  def test_unsupported_provider_raises_argument_error
    assert_raises(ArgumentError) do
      DecisionClient.from_env(env: { "DECISION_PROVIDER" => "unknown_provider" })
    end
  end

  def test_base_decision_client_methods_are_abstract
    base = DecisionClient.new
    assert_raises(NotImplementedError) { base.decide(context: "x", options: {}, instructions: "y") }
    assert_raises(NotImplementedError) { base.provider_name }
  end
end
