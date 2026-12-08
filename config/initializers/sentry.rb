if ENV["SENTRY_DISABLED"].to_s == "true"
  Rails.logger.info("Sentry disabled")
  return
end

Sentry.init do |config|
  dsn_key = Rails.env.production? ? :dsn_production : :dsn_staging
  dsn = ENV['SENTRY_DSN'].presence
  dsn ||= Rails.application.credentials.dig(:sentry, dsn_key) if Rails.root.join('config/credentials.yml.enc').file?
  config.dsn = dsn

  config.breadcrumbs_logger = [:active_support_logger, :http_logger]

  # Only send events to Sentry when a DSN is configured.
  config.enabled_environments = %w[production staging]

  # Add request data such as the URL and params to events.
  config.send_default_pii = true

  # Set traces_sample_rate to capture a percentage of transactions for
  # performance monitoring. Bugsink does not support traces, so 0.
  config.traces_sample_rate = 0
end
