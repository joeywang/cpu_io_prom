module CpuIoProm
  class SidekiqMiddleware
    def call(worker, job, queue)
      wall0 = CpuIoProm.wall_now
      cpu0 = CpuIoProm.thread_cpu_now
      yield
    ensure
      wall1 = CpuIoProm.wall_now
      cpu1 = CpuIoProm.thread_cpu_now

      wall_s = wall1 - wall0
      cpu_s = cpu1 - cpu0
      ratio = CpuIoProm.ratio(cpu_s, wall_s)

      labels = extract_labels(worker, job, queue)
      CpuIoProm.observe_job(wall_s, cpu_s, ratio, labels)
    end

    private

    def extract_labels(worker, job, queue)
      cfg = CpuIoProm.config
      labels = if cfg&.job_labeler
        cfg.job_labeler.call(worker, job, queue) || {}
      else
        w = job["wrapped"] || job["class"] || worker.class.name
        { worker: w, queue: queue }
      end

      sanitize_job_labels(labels).merge(sanitize_static_labels(cfg.static_labels))
    end

    def sanitize_job_labels(labels)
      {
        worker: (labels[:worker] || labels["worker"] || "unknown").to_s,
        queue: (labels[:queue] || labels["queue"] || "default").to_s
      }
    end

    def sanitize_static_labels(static_labels)
      static_labels.to_h.transform_keys(&:to_sym).transform_values(&:to_s)
    end
  end
end
