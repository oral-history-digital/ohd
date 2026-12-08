require "active_support/core_ext/integer/time"

Rails.application.configure do
  # Settings specified here will take precedence over those in config/application.rb.

  # Code is not reloaded between requests.
  config.cache_classes = true

  # Eager load code on boot. This eager loads most of Rails and
  # your application in memory, allowing both threaded web servers
  # and those relying on copy on write to perform better.
  # Rake tasks automatically ignore this option for performance.
  config.eager_load = true

  # Full error reports are disabled and caching is turned on.
  config.consider_all_requests_local       = false
  config.action_controller.perform_caching = true

  # Disable serving static files from the `/public` folder by default since
  # Apache or NGINX already handles this.
  config.public_file_server.enabled = ENV['RAILS_SERVE_STATIC_FILES'].present?


  # `config.assets.precompile` and `config.assets.version` have moved to config/initializers/assets.rb
  # Compress JavaScripts and CSS.
  #config.assets.js_compressor = :uglifier
  # config.assets.css_compressor = :sass

  # Do not fallback to assets pipeline if a precompiled asset is missed.
  #config.assets.compile = false

  # File storage configuration
  config.active_storage.service = :file_storage

  # Enable serving of images, stylesheets, and JavaScripts from an asset server.
  # config.action_controller.asset_host = 'http://assets.example.com'

  # Specifies the header that your server uses for sending files.
  # config.action_dispatch.x_sendfile_header = 'X-Sendfile' # for Apache
  # config.action_dispatch.x_sendfile_header = 'X-Accel-Redirect' # for NGINX

  # Mount Action Cable outside main process or domain
  # config.action_cable.mount_path = nil
  # config.action_cable.url = 'wss://example.com/cable'
  # config.action_cable.allowed_request_origins = [ 'http://example.com', /http:\/\/example.*/ ]

  # Force all access to the app over SSL, use Strict-Transport-Security, and use secure cookies.
  # config.force_ssl = true

  # Use the lowest log level to ensure availability of diagnostic information
  # when problems arise.
  config.log_level = :info

  # Prepend all log lines with the following tags.
  config.log_tags = [ :request_id ]

  # Use a different cache store in production.
  # config.cache_store = :mem_cache_store
  #config.cache_store = :redis_cache_store, { url: ENV['REDIS_URL'] }
  config.cache_store = :file_store, "#{Rails.root}/tmp/cache/application/"

  # Use a real queuing backend for Active Job (and separate queues per environment)
  # config.active_job.queue_adapter     = :resque
  # config.active_job.queue_name_prefix = "archive_#{Rails.env}"
  config.action_mailer.perform_caching = false

  # Ignore bad email addresses and do not raise email delivery errors.
  # Set this to true and configure the email server for immediate delivery to raise delivery errors.
  config.action_mailer.raise_delivery_errors = false

  # Enable locale fallbacks for I18n (makes lookups for any locale fall back to
  # the I18n.default_locale when a translation cannot be found).
  # If you're using I18n (>= 1.1.0) and Rails (< 5.2.2), this should be
  # 'config.i18n.fallbacks = [I18n.default_locale]'.

  # Send deprecation notices to registered listeners.
  config.active_support.deprecation = :notify

  # Use default logging formatter so that PID and timestamp are not suppressed.
  config.log_formatter = ::Logger::Formatter.new

  # Use a different logger for distributed setups.
  # require 'syslog/logger'
  # config.logger = ActiveSupport::TaggedLogging.new(Syslog::Logger.new 'app-name')

  if ENV["RAILS_LOG_TO_STDOUT"].present?
    logger           = ActiveSupport::Logger.new(STDOUT)
    logger.formatter = config.log_formatter
    config.logger = ActiveSupport::TaggedLogging.new(logger)
  end

  # Do not dump schema after migrations.
  config.active_record.dump_schema_after_migration = false

  config.action_mailer.default_url_options = { host: 'archiv.zwangsarbeit-archiv.de', protocol: 'https' }

  config.action_mailer.delivery_method = :smtp

  config.action_mailer.smtp_settings = {
    address: 'mail.fu-berlin.de',
    domain: 'cedis.fu-berlin.de',
    enable_starttls_auto: true
  }

  config.action_mailer.default_options = {
    return_path: 'da-bounce@cedis.fu-berlin.de'
  }

  # Capistrano links encrypted credentials; Kamal supplies secrets through env.
  config.require_master_key = Rails.root.join('config/credentials.yml.enc').file?

  allowed_domains = YAML.load_file(Rails.root.join('config/allowed_domains.yml')).fetch(Rails.env, [])
  extra_hosts = ENV.fetch('OHD_EXTRA_HOSTS', '').split(',').map(&:strip).reject(&:blank?)

  config.hosts = allowed_domains + extra_hosts

  # Keep production host authorization strict by default, but allow local
  # containerized smoke testing when explicitly opted in.
  if ENV["ALLOW_LOCALHOST_IN_PRODUCTION"] == "true"
    config.hosts << "localhost"
    config.hosts << "127.0.0.1"
    config.hosts << "portal.oral-history.localhost"
  end

  config.hosts << IPAddr.new("10.0.0.0/8")
  config.hosts << IPAddr.new("172.16.0.0/12")
  config.hosts << IPAddr.new("192.168.0.0/16")

  config.host_authorization = {
    exclude: ->(request) { request.path == "/up" }
  }

  config.hosts.uniq!
end
