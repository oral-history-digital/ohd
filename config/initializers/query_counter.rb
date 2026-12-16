require 'delegate'

if Rails.env.development?
  # Tracks SQL queries while preserving Rails' configured logging destination and level.
  class MyLogger < SimpleDelegator
    # Wraps the configured logger without opening another output stream.
    #
    # @param logger [Logger, ActiveSupport::BroadcastLogger] Rails logger
    def initialize(logger)
      @counter = 0
      super(logger)
    end

    # Counts a SQL notification independently of the logger's severity threshold.
    #
    # @return [Integer] Updated query count
    def count_query
      @counter += 1
    end

    # Clears the query count after a request.
    #
    # @return [Integer] Reset count
    def reset_query_count
      @counter = 0
    end

    # Reports the query count for the development controller callback.
    #
    # @return [String] Formatted query count
    def query_count
      "#{@counter} queries performed"
    end
  end

  query_logger = MyLogger.new(Rails.logger)
  ActiveRecord::Base.logger = query_logger
  ActiveSupport::Notifications.subscribe('sql.active_record') do
    query_logger.count_query
  end
end
