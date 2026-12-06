//! Signed announcement/update discovery; package installation is opt-in at build time.
use hbb_common::{
    bail,
    base64::{engine::general_purpose::STANDARD, Engine as _},
    config::Config,
    log,
    sodiumoxide::crypto::sign,
    ResultType,
};
use serde_json::Value;
use std::{
    io::Read,
    sync::{Mutex, Once},
    time::Duration,
};

lazy_static::lazy_static! {
    static ref CURRENT: Mutex<Value> = Mutex::new(serde_json::json!({"state":"not-configured","notifications":[]}));
    static ref UPDATE: Mutex<Value> = Mutex::new(serde_json::json!({"state":"not-configured","sequence":0}));
}

pub fn update_status() -> Value { UPDATE.lock().unwrap().clone() }
pub fn set_update_state(state: &str, sequence: u64) {
    let value=serde_json::json!({"state":state,"sequence":sequence,"at":chrono::Utc::now().timestamp()});
    *UPDATE.lock().unwrap()=value.clone();
    Config::set_option("egebest-update-state".into(),value.to_string());
}
pub fn role() -> &'static str { if cfg!(feature="egebest-operator") {"operator"} else {"customer"} }
pub fn msi_upgrade_code(role: &str) -> &'static str {
    if role == "operator" { "5C092704-D910-5AAC-AF71-2ED7D2DD9D3F" }
    else { "5A93FAEC-3B6F-5E11-9E90-5DE13B909AA7" }
}

pub fn current() -> Value {
    let mut value = CURRENT.lock().unwrap().clone();
    let now = chrono::Utc::now().timestamp();
    if let Some(items) = value["notifications"].as_array_mut() {
        items.retain(|item| {
            item["expiresAt"]
                .as_str()
                .and_then(|date| chrono::DateTime::parse_from_rfc3339(date).ok())
                .map_or(false, |date| date.timestamp() > now)
        });
    }
    value
}

pub(crate) fn fetch() -> ResultType<Value> {
    let Some(endpoint) = option_env!("EGEBEST_RELEASE_URL") else {
        bail!("Release endpoint not configured");
    };
    let Some(key) = option_env!("EGEBEST_RELEASE_PUBLIC_KEY") else {
        bail!("Release key not configured");
    };
    let url = url::Url::parse(endpoint)?;
    if url.scheme() != "https" || !url.username().is_empty() || url.password().is_some() {
        bail!("Release endpoint must be HTTPS without credentials");
    }
    let client = reqwest::blocking::Client::builder()
        .timeout(Duration::from_secs(15))
        .redirect(reqwest::redirect::Policy::none())
        .build()?;
    let response = client.get(url).send()?.error_for_status()?;
    let mut bytes = Vec::new();
    response.take(65537).read_to_end(&mut bytes)?;
    if bytes.len() > 65536 {
        bail!("Release manifest too large");
    }
    let envelope: Value = serde_json::from_slice(&bytes)?;
    let payload = STANDARD.decode(envelope["payload"].as_str().unwrap_or_default())?;
    let signature = STANDARD.decode(envelope["signature"].as_str().unwrap_or_default())?;
    let public_key = STANDARD.decode(key)?;
    let Some(public_key) = sign::PublicKey::from_slice(&public_key) else {
        bail!("Invalid release key");
    };
    let signature = sign::Signature::from_bytes(&signature)
        .map_err(|_| hbb_common::anyhow::anyhow!("Invalid release signature bytes"))?;
    if !sign::verify_detached(&signature, &payload, &public_key) {
        bail!("Invalid release signature");
    }
    let release: Value = serde_json::from_slice(&payload)?;
    let sequence = release["sequence"].as_u64().unwrap_or_default();
    let highest = Config::get_option("egebest-release-sequence")
        .parse::<u64>()
        .unwrap_or_default();
    validate_metadata(&release, highest, role(), chrono::Utc::now().timestamp())?;
    Config::set_option("egebest-release-sequence".into(), sequence.to_string());
    Ok(release)
}

fn validate_metadata(release: &Value, highest: u64, expected_role: &str, now: i64) -> ResultType<()> {
    let sequence=release["sequence"].as_u64().unwrap_or_default();
    let expires =
        chrono::DateTime::parse_from_rfc3339(release["expiresAt"].as_str().unwrap_or_default())?;
    let published =
        chrono::DateTime::parse_from_rfc3339(release["publishedAt"].as_str().unwrap_or_default())?;
    let msi = release["schema"] == 3 && release["packageFormat"] == "msi";
    let portable = option_env!("EGEBEST_PORTABLE")==Some("1") && release["schema"]==4 && release["packageFormat"]=="portable-exe" && expected_role=="customer";
    if (release["schema"] != 2 && !msi && !portable)
        || (option_env!("EGEBEST_PORTABLE")==Some("1") && !portable)
        || release["buildSequence"].as_u64().unwrap_or_default()==0
        || release["role"] != expected_role
        || release["channel"] != "stable"
        || release["rolloutPercent"].as_u64().map_or(true, |v| v>100)
        || release["paused"].as_bool().is_none()
        || (!msi && !portable && release["publisherThumbprints"].as_array().map_or(true, |pins| pins.is_empty() || pins.len()>4 || pins.iter().any(|p| p.as_str().map_or(true, |s| s.len()!=40 || !s.bytes().all(|c| c.is_ascii_hexdigit())))))
        || (msi && (release["upgradeCode"] != msi_upgrade_code(expected_role)
            || release["installedExeSha256"].as_str().map_or(true, |s| s.len()!=64 || !s.bytes().all(|c| c.is_ascii_hexdigit()))))
        || release["platform"] != "windows-x64"
        || sequence == 0
        || sequence < highest
        || expires.timestamp() <= now
        || published.timestamp() > now + 300
        || expires <= published
        || expires.timestamp() - published.timestamp() > 30 * 86400
    {
        bail!("Expired or invalid release metadata");
    }
    let Some(notifications) = release["notifications"].as_array() else {
        bail!("Invalid announcements");
    };
    if notifications.len() > 10 {
        bail!("Too many announcements");
    }
    for item in notifications {
        if item["id"]
            .as_str()
            .map_or(true, |s| s.is_empty() || s.len() > 64)
            || item["title"].as_str().map_or(true, |s| s.len() > 400)
            || item["body"].as_str().map_or(true, |s| s.len() > 4000)
        {
            bail!("Invalid announcement text");
        }
    }
    Ok(())
}

pub fn start() {
    static ONCE: Once = Once::new();
    if option_env!("EGEBEST_RELEASE_URL").is_none()
        || option_env!("EGEBEST_RELEASE_PUBLIC_KEY").is_none()
    {
        return;
    }
    ONCE.call_once(|| {
        if let Err(error) = std::thread::Builder::new()
            .name("egebest-releases".into())
            .spawn(|| {
                // Single daemon worker; sleeps between checks, no browser/webview.
                let jitter = u64::from(uuid::Uuid::new_v4().as_bytes()[0]);
                std::thread::sleep(Duration::from_secs(5 + jitter % 10));
                let mut last_request = Config::get_option("egebest-check-updates");
                loop {
                    match fetch() {
                        Ok(release) => {
                            *CURRENT.lock().unwrap() = release.clone();
                            #[cfg(target_os = "windows")]
                            if let Err(error) = crate::egebest_update::apply_when_idle(&release) {
                                set_update_state("failed",release["buildSequence"].as_u64().unwrap_or_default());
                                log::warn!("Egebest update deferred: {}", error);
                            }
                        }
                        Err(error) => { set_update_state("check-failed",0); log::warn!("EgeBEST release check: {}", error); },
                    }
                    if option_env!("EGEBEST_PORTABLE")==Some("1") { break; }
                    for _ in 0..((15 * 60 + jitter) / 30) {
                        std::thread::sleep(Duration::from_secs(30));
                        let request = Config::get_option("egebest-check-updates");
                        if request != last_request {
                            last_request = request;
                            break;
                        }
                    }
                }
            })
        {
            log::error!("Could not start release monitor: {}", error);
        }
    });
}

#[cfg(test)]
mod tests {
    use super::*;
    fn release() -> Value { serde_json::json!({"schema":2,"role":"customer","channel":"stable","platform":"windows-x64","sequence":10,"buildSequence":10,"paused":false,"rolloutPercent":100,"publisherThumbprints":["AB".repeat(20)],"publishedAt":"2026-11-09T00:00:00Z","expiresAt":"2026-11-10T00:00:00Z","notifications":[]}) }
    #[test]
    fn update_metadata_rejects_wrong_role_replay_expiry_and_untrusted_publisher() {
        let now=chrono::DateTime::parse_from_rfc3339("2026-11-09T01:00:00Z").unwrap().timestamp();
        let good=release();assert!(validate_metadata(&good,10,"customer",now).is_ok());
        assert!(validate_metadata(&good,10,"operator",now).is_err());
        assert!(validate_metadata(&good,11,"customer",now).is_err());
        assert!(validate_metadata(&good,10,"customer",now+86400).is_err());
        let mut bad=good.clone();bad["publisherThumbprints"]=serde_json::json!([]);assert!(validate_metadata(&bad,0,"customer",now).is_err());
        let mut paused=good.clone();paused["paused"]=serde_json::json!(true);paused["rolloutPercent"]=serde_json::json!(0);assert!(validate_metadata(&paused,10,"customer",now).is_ok());
        paused["rolloutPercent"]=serde_json::json!(101);assert!(validate_metadata(&paused,10,"customer",now).is_err());
    }
}
