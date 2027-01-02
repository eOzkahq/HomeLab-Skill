# Bounded monitoring stack

This example runs Prometheus, Grafana, and cAdvisor with memory limits of 512 MB, 256 MB, and 128 MB respectively. Prometheus retains 15 days of samples. Grafana's provisioning YAML is mounted read-only at `/etc/grafana/provisioning`; dashboard JSON files are mounted separately, read-only, at `/var/lib/grafana/dashboards`.

Set `GRAFANA_ADMIN_PASSWORD` to a private value before starting the stack. From the repository root, validate and start it with:

```sh
docker compose -f examples/monitoring/compose.yaml config
docker compose -f examples/monitoring/compose.yaml up -d
```

Grafana is available on port 3000, Prometheus on 9090, and cAdvisor on 8080. The provisioned fleet and node dashboards display cAdvisor container metrics. The `NodeUnreachable`, `DiskSpaceHigh`, and `MemoryPressure` alerts expect a Prometheus scrape job named `node` that exposes node-exporter metrics; add the appropriate node-exporter target to `prometheus.yml` for the host. `BackupStaleOrMissing` expects `backup_last_success_timestamp_seconds` from a backup metrics exporter. Until those targets/metrics are configured, the respective alerts report missing data.
