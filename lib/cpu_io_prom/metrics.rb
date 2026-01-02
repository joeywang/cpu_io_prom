module CpuIoProm
  module Metrics
    RATIO_BUCKETS = [0.01, 0.02, 0.05, 0.1, 0.2, 0.35, 0.5, 0.65, 0.8, 0.9, 0.95, 0.99].freeze

    def self.setup!(registry, cfg)
      prefix = cfg.metric_prefix
      static_keys = cfg.static_labels.keys.map(&:to_sym)
      req_labels = ([:controller, :action, :method, :status] + static_keys).uniq
      job_labels = ([:worker, :queue] + static_keys).uniq

      @req_wall = register_histogram(
        registry,
        :"#{prefix}_request_wall_seconds",
        docstring: "HTTP request wall time (seconds)",
        labels: req_labels,
        buckets: cfg.buckets
      )
      @req_cpu = register_histogram(
        registry,
        :"#{prefix}_request_cpu_seconds",
        docstring: "HTTP request CPU time (seconds, thread CPU)",
        labels: req_labels,
        buckets: cfg.buckets
      )
      @req_ratio = register_histogram(
        registry,
        :"#{prefix}_request_cpu_ratio",
        docstring: "HTTP request CPU/wall ratio (0..1)",
        labels: req_labels,
        buckets: RATIO_BUCKETS
      )

      @job_wall = register_histogram(
        registry,
        :"#{prefix}_job_wall_seconds",
        docstring: "Sidekiq job wall time (seconds)",
        labels: job_labels,
        buckets: cfg.buckets
      )
      @job_cpu = register_histogram(
        registry,
        :"#{prefix}_job_cpu_seconds",
        docstring: "Sidekiq job CPU time (seconds, thread CPU)",
        labels: job_labels,
        buckets: cfg.buckets
      )
      @job_ratio = register_histogram(
        registry,
        :"#{prefix}_job_cpu_ratio",
        docstring: "Sidekiq job CPU/wall ratio (0..1)",
        labels: job_labels,
        buckets: RATIO_BUCKETS
      )
    end

    def self.ready?
      !@req_wall.nil?
    end

    def self.req_wall = @req_wall
    def self.req_cpu = @req_cpu
    def self.req_ratio = @req_ratio

    def self.job_wall = @job_wall
    def self.job_cpu = @job_cpu
    def self.job_ratio = @job_ratio

    def self.register_histogram(registry, name, **opts)
      registry.histogram(name, **opts)
    rescue Prometheus::Client::Registry::AlreadyRegisteredError
      registry.get(name)
    end
    private_class_method :register_histogram
  end
end
