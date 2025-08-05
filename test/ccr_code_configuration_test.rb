# frozen_string_literal: true

require_relative "test_helper"

class CcrCodeConfigurationTest < Minitest::Test
  include TestHelpers

  def setup
    @config_dir = Dir.mktmpdir("claude_swarm_test")
    @original_dir = Dir.pwd
    Dir.chdir(@config_dir)
  end

  def teardown
    Dir.chdir(@original_dir)
    FileUtils.remove_entry(@config_dir) if Dir.exist?(@config_dir)
  end

  def test_swarm_command_parsing
    # Test default command behavior
    config_data = {
      "version" => 1,
      "swarm" => {
        "name" => "Test Swarm",
        "main" => "lead",
        "instances" => {
          "lead" => {
            "description" => "Lead developer",
            "model" => "sonnet",
          },
        },
      },
    }

    File.write("test-config.yml", YAML.dump(config_data))
    config = ClaudeSwarm::Configuration.new("test-config.yml", base_dir: @config_dir)
    assert_equal("claude", config.swarm_command)
  end

  def test_custom_swarm_command_parsing
    config_data = {
      "version" => 1,
      "swarm" => {
        "name" => "CCR Test Swarm", 
        "command" => "ccr code",
        "main" => "lead",
        "instances" => {
          "lead" => {
            "description" => "Lead developer",
            "model" => "sonnet",
          },
        },
      },
    }

    File.write("test-config.yml", YAML.dump(config_data))
    config = ClaudeSwarm::Configuration.new("test-config.yml", base_dir: @config_dir)
    assert_equal("ccr code", config.swarm_command)
  end

  def test_model_provider_parsing
    config_data = {
      "version" => 1,
      "swarm" => {
        "name" => "Provider Test Swarm",
        "command" => "ccr code", 
        "main" => "lead",
        "instances" => {
          "lead" => {
            "description" => "Lead developer",
            "model" => "openrouter,anthropic/claude-sonnet-4",
          },
        },
      },
    }

    File.write("test-config.yml", YAML.dump(config_data))
    config = ClaudeSwarm::Configuration.new("test-config.yml", base_dir: @config_dir)
    instance_config = config.main_instance_config

    assert_equal("anthropic/claude-sonnet-4", instance_config[:model])
    assert_equal("openrouter", instance_config[:model_provider])
    assert_equal("openrouter,anthropic/claude-sonnet-4", instance_config[:original_model])
  end

  def test_model_backward_compatibility
    config_data = {
      "version" => 1,
      "swarm" => {
        "name" => "Backward Compatibility Test",
        "main" => "lead",
        "instances" => {
          "lead" => {
            "description" => "Lead developer",
            "model" => "opus",
          },
        },
      },
    }

    File.write("test-config.yml", YAML.dump(config_data))
    config = ClaudeSwarm::Configuration.new("test-config.yml", base_dir: @config_dir)
    instance_config = config.main_instance_config

    assert_equal("opus", instance_config[:model])
    assert_nil(instance_config[:model_provider])
    assert_equal("opus", instance_config[:original_model])
  end

  def test_mixed_model_formats
    config_data = {
      "version" => 1,
      "swarm" => {
        "name" => "Mixed Format Test",
        "command" => "ccr code",
        "main" => "lead",
        "instances" => {
          "lead" => {
            "description" => "Lead developer using CCR",
            "model" => "openrouter,anthropic/claude-sonnet-4",
          },
          "assistant" => {
            "description" => "Assistant using traditional Claude",
            "model" => "haiku",
          },
        },
      },
    }

    File.write("test-config.yml", YAML.dump(config_data))
    config = ClaudeSwarm::Configuration.new("test-config.yml", base_dir: @config_dir)

    lead_config = config.instances["lead"]
    assistant_config = config.instances["assistant"]

    # Check lead (CCR format)
    assert_equal("anthropic/claude-sonnet-4", lead_config[:model])
    assert_equal("openrouter", lead_config[:model_provider])

    # Check assistant (traditional format)
    assert_equal("haiku", assistant_config[:model])
    assert_nil(assistant_config[:model_provider])
  end

  def test_empty_model_provider_handling
    config_data = {
      "version" => 1,
      "swarm" => {
        "name" => "Empty Provider Test",
        "main" => "lead",
        "instances" => {
          "lead" => {
            "description" => "Lead developer", 
            "model" => ",claude-3-opus",  # Edge case: leading comma
          },
        },
      },
    }

    File.write("test-config.yml", YAML.dump(config_data))
    config = ClaudeSwarm::Configuration.new("test-config.yml", base_dir: @config_dir)
    instance_config = config.main_instance_config

    assert_equal("claude-3-opus", instance_config[:model])
    assert_equal("", instance_config[:model_provider])
  end
end