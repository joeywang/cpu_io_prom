require "rails/railtie"

module CpuIoProm
  class Railtie < Rails::Railtie
    initializer "cpu_io_prom.configure" do |app|
      CpuIoProm.config ||= CpuIoProm::Config.new
      CpuIoProm.ensure_backend!

      app.middleware.insert_before(0, CpuIoProm::RackMiddleware)

      if defined?(Sidekiq)
        Sidekiq.configure_server do |config|
          config.server_middleware do |chain|
            chain.add CpuIoProm::SidekiqMiddleware
          end
        end
      end
    end
  end
end
