module CpuIoProm
  class RackMiddleware
    def initialize(app)
      @app = app
    end

    def call(env)
      wall0 = CpuIoProm.wall_now
      cpu0 = CpuIoProm.thread_cpu_now

      status = 500
      headers = nil
      body = nil
      error = nil

      begin
        status, headers, body = @app.call(env)
      rescue StandardError => e
        error = e
      ensure
        wall1 = CpuIoProm.wall_now
        cpu1 = CpuIoProm.thread_cpu_now

        wall_s = wall1 - wall0
        cpu_s = cpu1 - cpu0
        ratio = CpuIoProm.ratio(cpu_s, wall_s)

        labels = extract_labels(env, status)
        CpuIoProm.observe_request(wall_s, cpu_s, ratio, labels)
      end

      raise error if error
      [status, headers, body]
    end

    private

    def extract_labels(env, status)
      cfg = CpuIoProm.config
      labels = if cfg&.route_labeler
        cfg.route_labeler.call(env, status) || {}
      else
        params = env["action_dispatch.request.parameters"] || {}
        {
          controller: params["controller"] || "unknown",
          action: params["action"] || "unknown",
          method: env["REQUEST_METHOD"] || "UNKNOWN",
          status: status.to_s
        }
      end

      sanitize_request_labels(labels).merge(sanitize_static_labels(cfg.static_labels))
    end

    def sanitize_request_labels(labels)
      {
        controller: (labels[:controller] || labels["controller"] || "unknown").to_s,
        action: (labels[:action] || labels["action"] || "unknown").to_s,
        method: (labels[:method] || labels["method"] || "UNKNOWN").to_s,
        status: (labels[:status] || labels["status"] || "0").to_s
      }
    end

    def sanitize_static_labels(static_labels)
      static_labels.to_h.transform_keys(&:to_sym).transform_values(&:to_s)
    end
  end
end
