"""HTTPS static file server for the CountLens web build.

Usage: serve_https.py <web_dir> <cert.pem> <key.pem> <port>
"""
import functools
import http.server
import ssl
import sys

web_dir, cert, key, port = sys.argv[1], sys.argv[2], sys.argv[3], int(sys.argv[4])

handler = functools.partial(http.server.SimpleHTTPRequestHandler, directory=web_dir)
httpd = http.server.ThreadingHTTPServer(("0.0.0.0", port), handler)
ctx = ssl.SSLContext(ssl.PROTOCOL_TLS_SERVER)
ctx.load_cert_chain(cert, key)
httpd.socket = ctx.wrap_socket(httpd.socket, server_side=True)
httpd.serve_forever()
