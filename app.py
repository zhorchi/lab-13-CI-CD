import os, time
from flask import Flask, request, jsonify
from prometheus_client import Counter, Histogram, generate_latest
from UnleashClient import UnleashClient

app = Flask(__name__)
version = os.getenv('VERSION', 'v1')
flags = UnleashClient(url='http://unleash:4242/api/', app_name='lab13',
    custom_headers={'Authorization': '*:development.lab13-client'},
    refresh_interval=2)
flags.initialize_client()
requests = Counter('lab_requests', 'HTTP requests', ['version', 'status'])
latency = Histogram('lab_latency_seconds', 'Request latency', ['version'])
conversion = Counter('lab_conversions', 'Successful checkouts', ['version'])

@app.get('/')
def index():
    start = time.monotonic()
    user = {'userId': request.args.get('user', 'demo')}
    variant = flags.get_variant('checkout', user)
    enabled = flags.is_enabled('checkout', user)
    status = 500 if version == 'bad' else 200
    requests.labels(version, str(status)).inc()
    latency.labels(version).observe(time.monotonic() - start)
    if status == 200 and request.args.get('buy') == '1':
        conversion.labels(version).inc()
    return jsonify(version=version, feature=enabled,
        variant=variant['name'] if enabled else 'disabled'), status

@app.get('/health')
def health():
    return 'ok'

@app.get('/metrics')
def metrics():
    return generate_latest(), 200, {'Content-Type': 'text/plain'}

app.run(host='0.0.0.0', port=8080)
