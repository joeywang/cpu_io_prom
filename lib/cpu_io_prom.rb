require "prometheus/client"
require "prometheus/client/formats/text"

require_relative "cpu_io_prom/version"
require_relative "cpu_io_prom/config"
require_relative "cpu_io_prom/metrics"
require_relative "cpu_io_prom/exporter/client"
require_relative "cpu_io_prom/rack_middleware"
require_relative "cpu_io_prom/sidekiq_middleware"
require_relative "cpu_io_prom/metrics_app"
require_relative "cpu_io_prom/railtie" if defined?(Rails::Railtie)

module CpuIoProm
  class << self
    attr_accessor :registry, :config
  end

  self.registry = Prometheus::Client.registry

  def self.configure
    self.config ||= Config.new
    yield(config)
  end

  def self.wall_now
    Process.clock_gettime(Process::CLOCK_MONOTONIC)
  end

  def self.thread_cpu_now
    Process.clock_gettime(Process::CLOCK_THREAD_CPUTIME_ID)
  rescue StandardError
    Process.clock_gettime(Process::CLOCK_PROCESS_CPUTIME_ID)
  end

  def self.ratio(cpu_s, wall_s)
    return 0.0 if wall_s <= 0.0

    r = cpu_s / wall_s
    r = 0.0 if r < 0.0
    r = 1.0 if r > 1.0
    r
  end

  def self.observe_request(wall_s, cpu_s, ratio, labels)
    ensure_backend!
    if config.backend.to_sym == :prometheus_exporter
      Exporter::Client.observe("request", wall_s, cpu_s, ratio, labels, config)
    else
      Metrics.req_wall.observe(wall_s, labels: labels)
      Metrics.req_cpu.observe(cpu_s, labels: labels)
      Metrics.req_ratio.observe(ratio, labels: labels)
    end
  end

  def self.observe_job(wall_s, cpu_s, ratio, labels)
    ensure_backend!
    if config.backend.to_sym == :prometheus_exporter
      Exporter::Client.observe("job", wall_s, cpu_s, ratio, labels, config)
    else
      Metrics.job_wall.observe(wall_s, labels: labels)
      Metrics.job_cpu.observe(cpu_s, labels: labels)
      Metrics.job_ratio.observe(ratio, labels: labels)
    end
  end

  def self.ensure_backend!
    self.config ||= Config.new
    backend = config.backend.to_sym
    if backend == :prometheus_exporter
      Exporter::Client.ensure_ready!(config)
    else
      Metrics.setup!(registry, config) unless Metrics.ready?
    end
  end
end
