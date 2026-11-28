from urllib.parse import urlparse, urlunparse


class ResponseRewriter:
    def __init__(self, target_domain, proxy_origin, extra_domains=None):
        self.target_domain = target_domain
        self.proxy_origin = proxy_origin
        self.extra_domains = extra_domains or []
        self._target_host = (urlparse(target_domain).hostname or "").lower()
        self._origen = urlparse(proxy_origin)

    def _netloc(self):
        host = self._origen.hostname or ""
        puerto = self._origen.port
        if puerto and not (
            (self._origen.scheme == "http" and puerto == 80)
            or (self._origen.scheme == "https" and puerto == 443)
        ):
            return f"{host}:{puerto}"
        return host

    def _coincide(self, host, dominio):
        host = (host or "").lower()
        dominio = (dominio or "").lower()
        return bool(dominio) and (host == dominio or host.endswith("." + dominio))

    def _a_proxy(self, parsed):
        return urlunparse((
            self._origen.scheme,
            self._netloc(),
            parsed.path or "/",
            parsed.params,
            parsed.query,
            parsed.fragment,
        ))

    def rewrite_location_header(self, location):
        parsed = urlparse(location)
        host = parsed.hostname or ""

        if self._coincide(host, self._target_host):
            return self._a_proxy(parsed)

        for extra in self.extra_domains:
            if self._coincide(host, extra):
                return self._a_proxy(parsed)

        return location
