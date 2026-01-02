module CpuIoProm
  module Exporter
    class Client
      def self.ensure_ready!(cfg)
        require_exporter!
        return if ::PrometheusExporter::Client.default

        if cfg.exporter_host && cfg.exporter_port
          ::PrometheusExporter::Client.default =
            ::PrometheusExporter::Client.new(host: cfg.exporter_host, port: cfg.exporter_port)
        else
          raise "CpuIoProm exporter backend requires PrometheusExporter::Client.default or exporter_host/exporter_port"
        end
      end

      def self.observe(kind, wall_s, cpu_s, ratio, labels, cfg)
        require_exporter!
        payload = {
          type: cfg.exporter_type,
          kind: kind,
          metric_prefix: cfg.metric_prefix,
          labels: labels,
          wall_s: wall_s,
          cpu_s: cpu_s,
          ratio: ratio
        }

        client = ::PrometheusExporter::Client.default
        if client.respond_to?(:send_json)
          client.send_json(payload)
        else
          client.send(payload)
        end
      end

      def self.require_exporter!
        return if defined?(::PrometheusExporter::Client)

        raise LoadError, "prometheus_exporter is not available; add it to your Gemfile"
      end
      private_class_method :require_exporter!
    end
  end
end
