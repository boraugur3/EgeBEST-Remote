use hbb_common::config;

pub fn configure() {
    *config::APP_NAME.write().unwrap() = if option_env!("EGEBEST_TEST_BUILD")==Some("1") {"EgebestTechnicianTest"} else {"EgebestTechnician"}.to_owned();
    config::HARD_SETTINGS.write().unwrap()
        .insert("conn-type".into(), "outgoing".into());
    let mut options = config::OVERWRITE_SETTINGS.write().unwrap();
    for (key, value) in [
        ("custom-rendezvous-server", "rd.egebest.com:21116"),
        ("relay-server", "rd.egebest.com:21117"),
        ("key", "ZXP9nWjwokupiNDywUF2zb+LtygixW83Yk0M8eBt8Qk="),
        ("api-server", ""),
        ("allow-auto-update", "N"),
    ] {
        options.insert(key.to_owned(), value.to_owned());
    }
    config::BUILTIN_SETTINGS.write().unwrap()
        .insert("egebest-operator".into(), "Y".into());
}
