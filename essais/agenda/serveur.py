import http.server
class H(http.server.SimpleHTTPRequestHandler):
    extensions_map={**http.server.SimpleHTTPRequestHandler.extensions_map,'.ics':'text/calendar','.js':'text/javascript'}
http.server.ThreadingHTTPServer(('127.0.0.1',8000),H).serve_forever()
