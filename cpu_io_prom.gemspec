require_relative "lib/cpu_io_prom/version"

Gem::Specification.new do |spec|
  spec.name = "cpu_io_prom"
  spec.version = CpuIoProm::VERSION
  spec.authors = ["TODO"]
  spec.email = ["TODO"]
  spec.summary = "Prometheus metrics for CPU vs IO boundness in Rails and Sidekiq"
  spec.description = "Collects wall time, CPU time, and CPU ratio histograms for Rails requests and Sidekiq jobs."
  spec.license = "MIT"
  spec.required_ruby_version = ">= 2.7"

  spec.files = Dir["lib/**/*.rb", "README.md", "LICENSE.txt"]
  spec.require_paths = ["lib"]

  spec.add_dependency "prometheus-client", ">= 0.10"
  spec.add_dependency "railties", ">= 5.2"
end
