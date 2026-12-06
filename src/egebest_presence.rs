use hbb_common::{config::Config, log, ResultType};
use std::{io::Read, sync::{Mutex, Once}, time::Duration};
#[path = "egebest_reporting_consent.rs"]
mod reporting_consent;

lazy_static::lazy_static! {
    static ref NOTICES: Mutex<Vec<serde_json::Value>> = Mutex::new(Vec::new());
}

pub fn notifications() -> Vec<serde_json::Value> {
    let mut notices = NOTICES.lock().unwrap();
    notices.retain(|n| chrono::DateTime::parse_from_rfc3339(n["expiresAt"].as_str().unwrap_or_default())
        .map_or(false, |d| d.timestamp() > chrono::Utc::now().timestamp()));
    notices.clone()
}

pub fn device_id() -> String {
    let mut id=Config::get_option("egebest-device-id");
    if id.is_empty() { id=uuid::Uuid::new_v4().to_string();Config::set_option("egebest-device-id".into(),id.clone()); }
    id
}

pub fn start() {
    static START: Once = Once::new();
    let Some(endpoint) = option_env!("EGEBEST_CONTROL_URL") else { return; };
    START.call_once(|| {
        std::thread::spawn(move || {
            if let Err(error) = run(endpoint) {
                log::warn!("EgeBEST device status worker stopped: {error}");
            }
        });
    });
}

fn run(endpoint: &str) -> ResultType<()> {
    use hbb_common::password_security::{decrypt_str_or_original, encrypt_str_or_original};
    let base = url::Url::parse(endpoint)?;
    if base.scheme() != "https" || !base.username().is_empty() || base.password().is_some() {
        hbb_common::bail!("Device status requires HTTPS without URL credentials");
    }
    let id = device_id();
    // Inventory correlation only: the raw Windows machine identifier never leaves the device.
    use hbb_common::sha2::{Digest, Sha256};
    let machine_uuid = hbb_common::get_uuid();
    let machine_identity = if machine_uuid.is_empty() { id.as_bytes() } else { machine_uuid.as_slice() };
    let machine_key = hex::encode(Sha256::digest(
        [b"EgeBEST inventory v1:".as_slice(), machine_identity].concat()
    ));
    let stored = Config::get_option("egebest-device-token");
    let mut token = decrypt_str_or_original(&stored, "00").0;
    if token.is_empty() {
        token = format!("{}{}", uuid::Uuid::new_v4().simple(), uuid::Uuid::new_v4().simple());
        Config::set_option("egebest-device-token".into(), encrypt_str_or_original(&token, "00", 256));
    }
    let client = reqwest::blocking::Client::builder().timeout(Duration::from_secs(10))
        .redirect(reqwest::redirect::Policy::none()).build()?;
    let mut registered = false;
    loop {
        if !reporting_consent::enabled(&Config::get_option("egebest-reporting-consent")) {
            NOTICES.lock().unwrap().clear();
            std::thread::sleep(Duration::from_secs(2));
            continue;
        }
        #[cfg(feature = "egebest-customer")]
        let active = serde_json::from_str::<serde_json::Value>(&crate::egebest::status())?
            ["active"].as_u64().unwrap_or_default();
        #[cfg(not(feature = "egebest-customer"))]
        let active = crate::updater::egebest_controlling_session_count() as u64;
        let update=crate::egebest_releases::update_status();
        let payload = serde_json::json!({
            "deviceId": id,
            "machineKey": machine_key,
            "role": if cfg!(feature = "egebest-operator") { "operator" } else { "customer" },
            "name": std::env::var("COMPUTERNAME").unwrap_or_else(|_| "Windows cihazı".into()),
            "platform": "windows-x64", "version": format!("{}-egb{}", crate::VERSION, option_env!("EGEBEST_BUILD_SEQUENCE").unwrap_or("dev")),
            "activeConnections": active,
            "installed": crate::platform::is_installed(),
            "buildSequence": option_env!("EGEBEST_BUILD_SEQUENCE").unwrap_or("0").parse::<u64>().unwrap_or_default(),
            "updateState": update["state"], "updateSequence": update["sequence"],
        });
        let route = if registered { "heartbeat" } else { "enroll" };
        match client.post(base.join(route)?).bearer_auth(&token).json(&payload).send() {
            Ok(response) if response.status().is_success() => {
                registered = true;
                let mut raw = String::new();
                if response.take(65537).read_to_string(&mut raw).is_ok() && raw.len() <= 65536 {
                    if let Ok(value) = serde_json::from_str::<serde_json::Value>(&raw) {
                        let notices = value["notifications"].as_array().into_iter().flatten().take(10)
                            .filter(|n| n["id"].as_str().map_or(false, |s| s.len() <= 64)
                                && n["title"].as_str().map_or(false, |s| s.chars().count() <= 100)
                                && n["body"].as_str().map_or(false, |s| s.chars().count() <= 1000)
                                && chrono::DateTime::parse_from_rfc3339(n["expiresAt"].as_str().unwrap_or_default())
                                    .map_or(false, |d| d.timestamp() > chrono::Utc::now().timestamp()
                                        && d.timestamp() <= chrono::Utc::now().timestamp() + 30 * 86400))
                            .cloned().collect();
                        *NOTICES.lock().unwrap() = notices;
                    }
                }
            }
            Ok(response) if response.status().as_u16() == 404 => { registered = false; }
            Ok(response) => log::trace!("EgeBEST status endpoint returned {}", response.status()),
            Err(_) => log::trace!("EgeBEST status endpoint unavailable; retrying next interval"),
        }
        std::thread::sleep(Duration::from_secs(if registered { 60 } else { 300 }));
    }
}
