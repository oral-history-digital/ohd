require 'test_helper'

class ReactOnRailsPoolTest < ActiveSupport::TestCase
  test 'server rendering pool can be reset with configured options' do
    pool = ReactOnRails::ServerRenderingPool.reset_pool

    assert_instance_of ConnectionPool, pool
    assert_equal ReactOnRails.configuration.server_renderer_pool_size, pool.size
  end
end
