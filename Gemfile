source 'https://rubygems.org'

gem 'rdoc'
gem 'erb', '>= 6.0.4'
gem 'rails', '~> 8.1.4'
gem 'puma'
gem 'mysql2', '~> 0.5.6'
gem "redis", "~> 4.0"
gem 'pundit'
gem 'workflow-activerecord', '~> 6.0'
gem 'jquery-rails'
gem 'jquery-ui-rails'
gem 'will_paginate', '~> 3.3.1'
gem 'mini_magick'
gem 'mini_exiftool'
gem 'image_processing', '~> 1.2'
gem 'mime-types'
gem 'globalize', '~> 7.1.3'
gem 'activemodel-serializers-xml'
gem 'nokogiri'
gem 'fastercsv'
gem 'csv', '~> 3.2.0'
gem 'roo', "~> 3.0"
gem 'henkei'
gem 'webvtt-ruby'
gem 'oai_repository', git: 'https://github.com/grgr/oai_repository'
gem 'delayed_job_active_record', '~> 4.1.8'
gem 'daemons'
gem 'open4'
gem 'cyrillizer'
gem 'active_model_serializers', '~> 0.10.13'
gem 'rails-latex'
gem 'react_on_rails', '~> 14.0.4'
# react_on_rails < 16.2.0 requires connection_pool < 3.0, see
gem 'connection_pool', '< 3.0'
gem 'slim-rails'
gem 'iso-639'
gem 'countries'
gem 'font-awesome-rails'
gem 'rack-brotli', '~> 2.0'
gem 'rack-cors'
gem 'sprockets-rails'
gem 'rexml', '~> 3.4'
gem 'base64', '~> 0.2.0'
gem 'clamby', '~> 1.6.11'
gem 'sentry-ruby', '~> 6.6.0'
gem 'sentry-rails', '~> 6.6.0'

# Gems specific to public archive app:
gem 'unicode'
gem 'acts_as_taggable_on_steroids'
gem 'devise'
gem 'rotp'
gem 'webauthn'
gem "rqrcode", "~> 3.0"
gem 'doorkeeper', '~> 5.8.2'
gem 'doorkeeper-openid_connect', '~> 1.8.11'
gem 'activerecord-session_store'
gem 'rack-maintenance'
gem 'sunspot_rails', '~> 2.7.1'
gem 'sunspot_solr', '~> 2.7.1'
gem 'progress_bar'
gem 'shakapacker', '10.3.2'


group :test, :development do
  gem 'openapi-ruby', '~> 5.0', require: false
  gem "bundler-audit", "~> 0.9.1"
  gem "byebug", "~> 11.1"
  gem 'bcrypt_pbkdf'
  gem 'ed25519'
  gem 'pry'
  gem 'rubocop', require: false
  gem 'dotenv-rails', require: 'dotenv/load'
end

group :development do
  # Automatic tests
  gem 'rails-erd'
  gem 'guard-spork'
  gem 'capistrano', '~> 3.17.3'
  gem 'capistrano3-delayed-job', '~> 1.0'
  gem 'capistrano-rbenv'
  gem 'capistrano-rails'
  gem 'capistrano-passenger'
  gem 'rb-readline'
  gem 'foreman'
end

group :test do
  gem 'json_schemer', '~> 2.0'
  gem 'capybara'
  gem 'database_cleaner'
  # The test suite uses minitest/mock, which was removed in Minitest 6.
  gem 'minitest', '~> 5.0'
  gem 'minitest-retry'
  gem 'spork' # faster tests
  gem 'pdf-inspector', require: "pdf/inspector"
  gem 'pdf-reader'
  gem 'selenium-webdriver'
  gem 'simplecov'
end

group :production do
  gem 'execjs'
  gem 'uglifier'
end

#gem 'mini_racer', platforms: :ruby
gem 'mini_racer', '~> 0.16.0', platforms: :ruby

# Deploy this application anywhere as a Docker container [https://kamal-deploy.org]
group :kamal, optional: true do
  gem "kamal", require: false
  gem 'kamal_podman', git: 'https://github.com/grgr/kamal_podman.git', branch: 'main'
end

# Add HTTP asset caching/compression and X-Sendfile acceleration to Puma [https://github.com/basecamp/thruster/]
gem "thruster", require: false

# TODO: ruby 2.7 fixes
gem 'net-http'
gem 'uri', '>= 0.13.1'

gem "brakeman", "~> 8.1", :groups => [:development, :test], :require => false
