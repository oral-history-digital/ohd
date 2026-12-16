# frozen_string_literal: true

require "kamal_podman"

# Supports anonymous GHCR pulls with Kamal 2.12, whose registry validator and
# pull workflow otherwise require credentials. Loaded only by bin/kamal for
# --skip-push without GitHub credentials, after the Podman overrides.
module OhdPublicImage
  # Allows absent credentials only for the application's GHCR registry.
  module RegistryValidation
    private

    # Preserves normal validation for credentials and accessory registries.
    #
    # @param key [String] Registry credential field being validated
    # @return [void]
    def validate_string_or_one_item_array!(key)
      return if context == "registry" && config["server"] == "ghcr.io" &&
        config["username"].blank? && config["password"].blank?

      super
    end
  end

  # Avoids logging in when pulling the public application image.
  module RegistryCommands
    # Builds a login command, or a no-op for the anonymous application registry.
    #
    # @param registry_config [Kamal::Configuration::Registry, nil] Registry override
    # @return [Array] Command arguments for SSHKit
    def login(registry_config: nil)
      registry = registry_config || config.registry
      if registry.equal?(config.registry) && registry.server == "ghcr.io" &&
          registry.username.blank? && registry.password.blank?
        [ "true" ]
      else
        super
      end
    end
  end
end

Kamal::Configuration::Validator::Registry.prepend(OhdPublicImage::RegistryValidation)
Kamal::Commands::Registry.prepend(OhdPublicImage::RegistryCommands)
