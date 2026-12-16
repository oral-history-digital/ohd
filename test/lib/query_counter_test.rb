require 'test_helper'
require 'minitest/mock'
require 'stringio'

# Checks development query counting without replacing Rails' logging configuration.
class QueryCounterTest < ActiveSupport::TestCase
  test 'uses the Rails logger and counts SQL independently of its level' do
    output = StringIO.new
    configured_logger = ActiveSupport::Logger.new(output)
    configured_logger.level = Logger::WARN
    original_logger = ActiveRecord::Base.logger
    subscriber = nil

    capture_subscription = lambda do |event, &callback|
      assert_equal 'sql.active_record', event
      subscriber = callback
    end

    Rails.stub(:env, ActiveSupport::StringInquirer.new('development')) do
      Rails.stub(:logger, configured_logger) do
        ActiveSupport::Notifications.stub(:subscribe, capture_subscription) do
          load Rails.root.join('config/initializers/query_counter.rb')
        end
      end
    end

    logger = ActiveRecord::Base.logger
    logger.debug('SQL debug message')
    assert_empty output.string
    logger.warn('warning message')
    assert_includes output.string, 'warning message'
    assert_equal Logger::WARN, logger.level

    subscriber.call
    assert_equal '1 queries performed', logger.query_count
    logger.reset_query_count
    assert_equal '0 queries performed', logger.query_count

    logger.level = Logger::INFO
    assert_equal Logger::INFO, configured_logger.level
  ensure
    ActiveRecord::Base.logger = original_logger
  end
end
