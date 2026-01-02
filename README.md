# CpuIoProm

Prometheus histograms for Rails requests and Sidekiq jobs that capture:

- wall seconds
- CPU seconds (thread CPU where available)
- CPU ratio (CPU / wall, 0..1)

The labels are low-cardinality by default: controller/action/method/status for Rails and worker/queue for Sidekiq.

## Installation

Add to your Gemfile:

```ruby
gem "cpu_io_prom"
```

## Rails usage (prometheus-client)

Create an initializer:

```ruby
CpuIoProm.configure do |c|
  c.metric_prefix = "myapp"
  c.static_labels = { app: "myapp", env: Rails.env }
  # c.route_labeler = ->(env, status) { { controller: "...", action: "...", method: "...", status: status } }
end
```

Expose metrics in `config/routes.rb`:

```ruby
Rails.application.routes.draw do
  get "/metrics", to: CpuIoProm::MetricsApp.new
end
```

## Rails usage (prometheus_exporter)

Add to your Gemfile:

```ruby
gem "prometheus_exporter"
```

Configure the backend and exporter client:

```ruby
CpuIoProm.configure do |c|
  c.backend = :prometheus_exporter
  c.metric_prefix = "myapp"
  c.static_labels = { app: "myapp", env: Rails.env }
  c.exporter_host = "127.0.0.1"
  c.exporter_port = 1234
  # c.exporter_type = "cpu_io_prom"
end
```

In your exporter process, register the collector:

```ruby
require "prometheus_exporter/server"
require "cpu_io_prom/exporter/collector"

server = PrometheusExporter::Server::WebServer.new
server.collectors << CpuIoProm::Exporter::Collector.new(
  metric_prefix: "myapp",
  static_label_keys: [:app, :env],
  type: "cpu_io_prom"
)
server.start
```

## Sidekiq usage

If Sidekiq is loaded in your app, the server middleware is auto-installed by the Railtie.
Optionally map or normalize worker labels:

```ruby
CpuIoProm.configure do |c|
  c.job_labeler = ->(worker, job, queue) do
    klass = job["wrapped"] || job["class"] || worker.class.name
    { worker: klass.to_s.split("::").last, queue: queue }
  end
end
```

## Metrics names

With prefix `myapp`:

- `myapp_request_wall_seconds`
- `myapp_request_cpu_seconds`
- `myapp_request_cpu_ratio`
- `myapp_job_wall_seconds`
- `myapp_job_cpu_seconds`
- `myapp_job_cpu_ratio`

## Notes

- Keep labels low-cardinality (no raw paths or ids).
- Secure `/metrics` behind auth or internal access.
- When using `prometheus_exporter`, ensure the collector uses the same `metric_prefix` and `static_label_keys` as the app.
