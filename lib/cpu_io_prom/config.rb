module CpuIoProm
  class Config
    attr_accessor :metric_prefix, :buckets, :route_labeler, :job_labeler, :static_labels
    attr_accessor :backend, :exporter_host, :exporter_port, :exporter_type

    def initialize
      @metric_prefix = "app"
      @buckets = [0.001, 0.0025, 0.005, 0.01, 0.025, 0.05, 0.1, 0.25, 0.5, 1, 2.5, 5, 10]
      @route_labeler = nil
      @job_labeler = nil
      @static_labels = {}
      @backend = :prometheus_client
      @exporter_host = nil
      @exporter_port = nil
      @exporter_type = "cpu_io_prom"
    end
  end
end
