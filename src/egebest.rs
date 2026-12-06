use crate::egebest_policy::SupportPolicy;
use hbb_common::{config, password_security};
use std::{sync::Mutex, time::Instant};

lazy_static::lazy_static! {
    static ref POLICY: Mutex<SupportPolicy> = Mutex::new(SupportPolicy::default());
    pub static ref UI_STATUS: Mutex<String> = Mutex::new("{}".to_owned());
}

pub fn configure() {
    *config::APP_NAME.write().unwrap() = if option_env!("EGEBEST_PORTABLE")==Some("1") {"EgebestPortable"} else if option_env!("EGEBEST_TEST_BUILD")==Some("1") {"EgebestRemoteTest"} else {"EgebestRemote"}.to_owned();
    if option_env!("EGEBEST_PORTABLE")==Some("1") {
        config::HARD_SETTINGS.write().unwrap().insert("disable-installation".into(), "Y".into());
    }
    config::HARD_SETTINGS
        .write()
        .unwrap()
        .insert("conn-type".into(), "incoming".into());
    let mut options = config::OVERWRITE_SETTINGS.write().unwrap();
    for (key, value) in [
        ("custom-rendezvous-server", "rd.egebest.com:21116"),
        ("relay-server", "rd.egebest.com:21117"),
        ("key", "ZXP9nWjwokupiNDywUF2zb+LtygixW83Yk0M8eBt8Qk="),
        ("api-server", ""),
        ("access-mode", "custom"),
        ("enable-keyboard", "Y"),
        ("enable-clipboard", "Y"),
        ("enable-file-transfer", "Y"),
        ("verification-method", "use-temporary-password"),
        ("approve-mode", "password"),
        ("temporary-password-length", "8"),
        ("allow-auto-disconnect", "N"),
        ("allow-auto-update", "N"),
        ("allow-hide-cm", "N"),
    ] {
        options.insert(key.to_owned(), value.to_owned());
    }
    config::BUILTIN_SETTINGS
        .write()
        .unwrap()
        .insert("egebest-customer".into(), "Y".into());
}

// Called in the server process on password reads AND authentication attempts.
// The Flutter window is not the authority for expiry.
pub fn expire_password() {
    let mut policy = POLICY.lock().unwrap();
    if policy.expire(Instant::now()) {
        password_security::update_temporary_password();
    }
}

pub fn connected(id: i32) -> bool {
    POLICY.lock().unwrap().connected(id)
}
pub fn disconnected(id: i32) {
    POLICY.lock().unwrap().disconnected(id, Instant::now());
}

pub fn begin_update() -> bool {
    POLICY.lock().unwrap().begin_update(Instant::now())
}
pub fn end_update() {
    POLICY.lock().unwrap().end_update();
}

pub fn status() -> String {
    expire_password();
    let policy = POLICY.lock().unwrap();
    let mut release = crate::egebest_releases::current();
    if let Some(notices) = release["notifications"].as_array_mut() {
        notices.extend(crate::egebest_presence::notifications());
    }
    serde_json::json!({
        "active": policy.active_count(),
        "updating": policy.updating(),
        "reconnectSeconds": policy.remaining_seconds(Instant::now()),
        "release": release,
    })
    .to_string()
}
