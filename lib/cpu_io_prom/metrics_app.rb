module CpuIoProm
  class MetricsApp
    def call(_env)
      body = Prometheus::Client::Formats::Text.marshal(CpuIoProm.registry)
      [200, { "Content-Type" => Prometheus::Client::Formats::Text::CONTENT_TYPE }, [body]]
    end
  end
end
