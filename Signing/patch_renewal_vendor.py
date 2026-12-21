#!/usr/bin/env python3
"""Modify only the staged, byte-verified vendor copy."""
from pathlib import Path
import sys
def replace(s, old, new):
    if s.count(old) != 1:
        raise ValueError('Unexpected vendor anchor: ' + old[:100])
    return s.replace(old,new,1)
def portal(s):
    old = '''        let resp = self.gs.http.post(&url).headers(self.headers().await?)
            .body(crate::pairing::record::plist_xml(&body)).send().await
            .map_err(|e| err(format!("developer services: {e}")))?;
        let status = resp.status();
        let text = resp.text().await.map_err(|e| err(e.to_string()))?;
        let reply: Dictionary = plist::from_bytes(text.as_bytes())
            .map_err(|_| err(format!("developer services answered HTTP {status}: {}", text.chars().take(160).collect::<String>())))?;'''
    new = '''        let headers = self.headers().await.map_err(|e| {
            if e.code != 0 { e }
            else if e.message == "renewal_identity_missing" || e.message == "renewal_identity_rejected" { e }
            else { err("portal_headers_failed") }
        })?;
        let resp = self.gs.http.post(&url).headers(headers)
            .body(crate::pairing::record::plist_xml(&body)).send().await
            .map_err(|e| err(if e.is_timeout() { "portal_transport_timeout" } else if e.is_connect() { "portal_transport_connect" } else { "portal_transport_failed" }))?;
        let status = resp.status();
        let bytes = resp.bytes().await.map_err(|_| err("portal_body_failed"))?;
        let reply: Dictionary = plist::from_bytes(&bytes)
            .map_err(|_| err(format!("portal_http_{}", status.as_u16())))?;'''
    s=replace(s,old,new)
    return replace(s,'''        Ok(reply)
    }

    pub async fn teams''','''        if !status.is_success() { return Err(err(format!("portal_http_{}", status.as_u16()))); }
        Ok(reply)
    }

    pub async fn teams''')
def anisette(s):
    s=replace(s,'''            if self.adi_pb.is_none() {
                self.provision(gs).await?;
            }''','''            if self.adi_pb.is_none() {
                if crate::renewal_only() { return Err("renewal_identity_missing".into()); }
                self.provision(gs).await?;
            }''')
    s=replace(s,'''                    if message.contains("-45061") {
                        self.forget();''','''                    if message.contains("-45061") {
                        if crate::renewal_only() { return Err("renewal_identity_rejected".into()); }
                        self.forget();''')
    old = '''        let mut a = Anisette { server: server.into(), info,
                               keychain_id: rand::random(), adi_pb: None };
        if let Ok(Value::Dictionary(d)) = plist::from_file::<_, Value>(a.state_path()) {
            if let (Some(id), Some(pb)) = (d.get("keychain_identifier").and_then(Value::as_data),
                                           d.get("adi_pb").and_then(Value::as_data)) {
                if let Ok(id) = id.try_into() {
                    a.keychain_id = id;
                    a.adi_pb = Some(pb.to_vec());
                }
            }
        }'''
    new = '''        let mut a = Anisette { server: server.into(), info,
                               keychain_id: rand::random(), adi_pb: None };
        // Prefer the exact (server, client-info) identity. If the server
        // changed its advertised client-info, recover only when exactly one
        // complete identity for this server exists. Never guess between
        // multiple identities or provision a replacement during renewal.
        let load_identity = |path: &std::path::Path| -> Option<([u8; 16], Vec<u8>)> {
            let Value::Dictionary(d) = plist::from_file::<_, Value>(path).ok()? else { return None; };
            let id = d.get("keychain_identifier")?.as_data()?;
            let keychain_id: [u8; 16] = id.as_slice().try_into().ok()?;
            let pb = d.get("adi_pb")?.as_data()?.to_vec();
            if pb.is_empty() { return None; }
            Some((keychain_id, pb))
        };
        let exact = a.state_path();
        let mut identity = load_identity(&exact);
        if identity.is_none() {
            let host = server.trim_start_matches("https://").replace(['/', ':'], "_");
            let prefix = format!("anisette-{host}-");
            let mut matches = Vec::new();
            if let Ok(entries) = std::fs::read_dir(state::home()) {
                for entry in entries.flatten() {
                    let path = entry.path();
                    let name = entry.file_name();
                    let name = name.to_string_lossy();
                    if name.starts_with(&prefix) && name.ends_with(".plist") && path != exact {
                        if let Some(saved) = load_identity(&path) { matches.push(saved); }
                    }
                }
            }
            if matches.len() == 1 { identity = matches.pop(); }
        }
        if let Some((id, pb)) = identity {
            a.keychain_id = id;
            a.adi_pb = Some(pb);
        }'''
    s=replace(s,old,new)
    old = '''                Some("Headers") => return Ok(Headers {
                    machine_id: text("X-Apple-I-MD-M").unwrap_or_default(),
                    otp: text("X-Apple-I-MD").unwrap_or_default(),
                    routing_info: text("X-Apple-I-MD-RINFO").unwrap_or_else(|| "17106176".into()),
                    device_id: self.device_id(),
                }),'''
    new = '''                Some("Headers") => {
                    // Persist a recovered identity under the current advertised
                    // client-info key only after the server accepted its headers.
                    self.save();
                    return Ok(Headers {
                        machine_id: text("X-Apple-I-MD-M").unwrap_or_default(),
                        otp: text("X-Apple-I-MD").unwrap_or_default(),
                        routing_info: text("X-Apple-I-MD-RINFO").unwrap_or_else(|| "17106176".into()),
                        device_id: self.device_id(),
                    });
                },'''
    return replace(s,old,new)
def main(root):
    p=Path(root)/'src/apple/portal.rs'; q=Path(root)/'src/apple/anisette.rs'
    a,b=portal(p.read_text()),anisette(q.read_text())
    p.write_text(a); q.write_text(b)
if __name__=='__main__': main(sys.argv[1])
