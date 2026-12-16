# frozen_string_literal: true

# Standalone deployment checks; no Rails application or database is loaded.
require "minitest/autorun"
require "ostruct"
require_relative "../../.kamal/public_image"

describe "Public Kamal image deployment" do
  it "accepts anonymous application GHCR configuration" do
    registry = Kamal::Configuration::Registry.new(
      config: { "registry" => { "server" => "ghcr.io" } }, secrets: {}
    )
    commands = Kamal::Commands::Registry.new(OpenStruct.new(registry: registry))

    assert_equal [ "true" ], commands.login
  end

  it "keeps authenticated GHCR login" do
    registry = Kamal::Configuration::Registry.new(
      config: { "registry" => {
        "server" => "ghcr.io", "username" => "deploy-user", "password" => "test-token"
      } }, secrets: {}
    )
    commands = Kamal::Commands::Registry.new(OpenStruct.new(registry: registry))

    assert_includes commands.login.map(&:to_s), "login"
    refute_equal [ "true" ], commands.login
  end

  it "rejects partially supplied credentials" do
    [ { "username" => "deploy-user" }, { "password" => "test-token" } ].each do |credentials|
      assert_raises(Kamal::ConfigurationError) do
        Kamal::Configuration::Registry.new(
          config: { "registry" => { "server" => "ghcr.io" }.merge(credentials) }, secrets: {}
        )
      end
    end
  end

  it "preserves authentication requirements for other registries" do
    assert_raises(Kamal::ConfigurationError) do
      Kamal::Configuration::Registry.new(
        config: { "registry" => { "server" => "docker.io" } }, secrets: {}
      )
    end
  end

  it "preserves authentication requirements for accessory registries" do
    assert_raises(Kamal::ConfigurationError) do
      Kamal::Configuration::Registry.new(
        config: { "registry" => { "server" => "ghcr.io" } }, secrets: {},
        context: "accessories/private/registry"
      )
    end
  end

  it "preserves validation of unknown registry options" do
    assert_raises(Kamal::ConfigurationError) do
      Kamal::Configuration::Registry.new(
        config: { "registry" => { "server" => "ghcr.io", "unexpected" => true } }, secrets: {}
      )
    end
  end
end
