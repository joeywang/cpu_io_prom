require "prometheus_exporter/server/type_collector"
require "prometheus_exporter/metric/histogram"

module CpuIoProm
  module Exporter
    class Collector < ::PrometheusExporter::Server::TypeCollector
      DEFAULT_BUCKETS = [0.001, 0.0025, 0.005, 0.01, 0.025, 0.05, 0.1, 0.25, 0.5, 1, 2.5, 5, 10].freeze
      RATIO_BUCKETS = [0.01, 0.02, 0.05, 0.1, 0.2, 0.35, 0.5, 0.65, 0.8, 0.9, 0.95, 0.99].freeze

      def initialize(metric_prefix: "app", buckets: nil, ratio_buckets: nil, static_label_keys: [], type: "cpu_io_prom")
        @metric_prefix = metric_prefix
        @buckets = buckets || DEFAULT_BUCKETS
        @ratio_buckets = ratio_buckets || RATIO_BUCKETS
        @static_label_keys = static_label_keys.map(&:to_sym)
        @type = type
        build_metrics
      end

      def type
        @type
      end

      def collect(obj)
        return unless obj.is_a?(Hash)

        kind = obj["kind"]
        labels = symbolize(obj["labels"] || {})

        case kind
        when "request"
          labels = sanitize_request_labels(labels)
          observe_request(obj, labels)
        when "job"
          labels = sanitize_job_labels(labels)
          observe_job(obj, labels)
        end
      end

      def metrics
        [
          @req_wall, @req_cpu, @req_ratio,
          @job_wall, @job_cpu, @job_ratio
        ]
      end

      private

      def build_metrics
        req_labels = ([:controller, :action, :method, :status] + @static_label_keys).uniq
        job_labels = ([:worker, :queue] + @static_label_keys).uniq

        @req_wall = histogram("#{@metric_prefix}_request_wall_seconds",
          "HTTP request wall time (seconds)",
          req_labels,
          @buckets
        )
        @req_cpu = histogram("#{@metric_prefix}_request_cpu_seconds",
          "HTTP request CPU time (seconds, thread CPU)",
          req_labels,
          @buckets
        )
        @req_ratio = histogram("#{@metric_prefix}_request_cpu_ratio",
          "HTTP request CPU/wall ratio (0..1)",
          req_labels,
          @ratio_buckets
        )

        @job_wall = histogram("#{@metric_prefix}_job_wall_seconds",
          "Sidekiq job wall time (seconds)",
          job_labels,
          @buckets
        )
        @job_cpu = histogram("#{@metric_prefix}_job_cpu_seconds",
          "Sidekiq job CPU time (seconds, thread CPU)",
          job_labels,
          @buckets
        )
        @job_ratio = histogram("#{@metric_prefix}_job_cpu_ratio",
          "Sidekiq job CPU/wall ratio (0..1)",
          job_labels,
          @ratio_buckets
        )
      end

      def histogram(name, doc, labels, buckets)
        ::PrometheusExporter::Metric::Histogram.new(name, doc, labels: labels, buckets: buckets)
      end

      def observe_request(obj, labels)
        @req_wall.observe(obj["wall_s"].to_f, labels: labels)
        @req_cpu.observe(obj["cpu_s"].to_f, labels: labels)
        @req_ratio.observe(obj["ratio"].to_f, labels: labels)
      end

      def observe_job(obj, labels)
        @job_wall.observe(obj["wall_s"].to_f, labels: labels)
        @job_cpu.observe(obj["cpu_s"].to_f, labels: labels)
        @job_ratio.observe(obj["ratio"].to_f, labels: labels)
      end

      def sanitize_request_labels(labels)
        base = {
          controller: (labels[:controller] || "unknown").to_s,
          action: (labels[:action] || "unknown").to_s,
          method: (labels[:method] || "UNKNOWN").to_s,
          status: (labels[:status] || "0").to_s
        }
        static = extract_static_labels(labels)
        base.merge(static)
      end

      def sanitize_job_labels(labels)
        base = {
          worker: (labels[:worker] || "unknown").to_s,
          queue: (labels[:queue] || "default").to_s
        }
        static = extract_static_labels(labels)
        base.merge(static)
      end

      def extract_static_labels(labels)
        @static_label_keys.each_with_object({}) do |key, acc|
          acc[key] = (labels[key] || "unknown").to_s
        end
      end

      def symbolize(hash)
        hash.each_with_object({}) { |(k, v), acc| acc[k.to_sym] = v }
      end
    end
  end
end
