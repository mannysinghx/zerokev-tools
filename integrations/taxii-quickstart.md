# Critical CVE Feeds & STIX 2.1 / TAXII 2.1 Quickstart

ZeroKEV provides both **open, unauthenticated Critical CVE feeds** and **standards-grade STIX 2.1 / TAXII 2.1 collections** for enterprise SIEM and TIP ingestion (Splunk, Microsoft Sentinel, Elastic, Wazuh, QRadar, Chronicle, MISP, OpenCTI).

---

## 1. Open Critical & Exploited CVE Feeds (No API Key)

**RSS 2.0 Feed**
```sh
curl -fsSL https://zerokev.com/cve/critical/rss.xml
```

**JSON Feed**
```sh
curl -fsSL https://zerokev.com/cve/critical/feed.json | head -n 40
```

Browse interactively at **[https://zerokev.com/cve/critical](https://zerokev.com/cve/critical)**.

---

## 2. STIX 2.1 / TAXII 2.1 Discovery (API Key Required)

Create an API key at **[https://zerokev.com/developer](https://zerokev.com/developer)** and inspect the full setup guide at **[https://zerokev.com/taxii](https://zerokev.com/taxii)**.

```sh
# TAXII 2.1 Discovery endpoint
curl -fsSL https://zerokev.com/api/taxii/ \
  -H "Accept: application/taxii+json;version=2.1" \
  -H "Authorization: Bearer YOUR_API_KEY"
```

---

## 3. REST API Enrichment Documentation

- **API Docs & OpenAPI:** [https://zerokev.com/api-docs](https://zerokev.com/api-docs)
- **Developer Key Signup:** [https://zerokev.com/developer](https://zerokev.com/developer)
- **SIEM / SOAR Integrations:** [https://zerokev.com/integrations](https://zerokev.com/integrations)
