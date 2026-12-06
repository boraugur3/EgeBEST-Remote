use hbb_common::{
    bail,
    sha2::{Digest, Sha256},
    ResultType,
};
use serde_json::Value;
use std::{
    fs::OpenOptions,
    io::{Read, Write},
    time::Duration,
};

pub fn enabled() -> bool {
    option_env!("EGEBEST_AUTO_UPDATE") == Some("1")
        && option_env!("EGEBEST_RELEASE_PUBLIC_KEY").is_some()
        && option_env!("EGEBEST_BUILD_SEQUENCE").is_some()
}

// The caller has already verified the signed release envelope and its lifetime.
pub fn apply_when_idle(release: &Value) -> ResultType<()> {
    let sequence = release["buildSequence"].as_u64().unwrap_or_default();
    if option_env!("EGEBEST_PORTABLE")==Some("1") {
        let installed=option_env!("EGEBEST_BUILD_SEQUENCE").unwrap_or("0").parse::<u64>()?;
        crate::egebest_releases::set_update_state(if sequence<=installed {"current"} else {"restart-update"}, sequence);
        return Ok(());
    }
    if !enabled() || !crate::platform::is_installed() {
        crate::egebest_releases::set_update_state(if enabled() {"portable"} else {"disabled"}, sequence);
        return Ok(());
    }
    let installed = option_env!("EGEBEST_BUILD_SEQUENCE")
        .unwrap_or("0")
        .parse::<u64>()?;
    if sequence <= installed {
        crate::egebest_releases::set_update_state("current",sequence);
        return Ok(());
    }
    if release["role"] != crate::egebest_releases::role() { bail!("Wrong update role"); }
    if release["paused"] == true {
        crate::egebest_releases::set_update_state("paused",sequence);return Ok(());
    }
    let device = crate::egebest_presence::device_id();
    let bucket = Sha256::digest(device.as_bytes())[0] as u64 * 100 / 256;
    if bucket >= release["rolloutPercent"].as_u64().unwrap_or(0) {
        crate::egebest_releases::set_update_state("scheduled",sequence);return Ok(());
    }
    if !crate::updater::has_no_active_conns() {
        crate::egebest_releases::set_update_state("waiting-session",sequence);return Ok(());
    }
    let sha = release["sha256"].as_str().unwrap_or_default();
    let msi = release["schema"] == 3 && release["packageFormat"] == "msi";
    let extension = if msi { "msi" } else { "exe" };
    let size = release["size"].as_u64().unwrap_or_default();
    if sha.len() != 64
        || !sha.bytes().all(|c| c.is_ascii_hexdigit())
        || size == 0
        || size > 512 * 1024 * 1024
        || release["packageFile"] != format!("{sha}.{extension}")
    {
        bail!("Invalid update artifact");
    }
    // Do not even download while the customer is using a support session.
    #[cfg(feature="egebest-customer")]
    if !crate::egebest::begin_update() {
        crate::egebest_releases::set_update_state("waiting-session",sequence);
        return Ok(());
    }
    struct AdmissionGuard;
    impl Drop for AdmissionGuard {
        fn drop(&mut self) {
            #[cfg(feature="egebest-customer")]
            crate::egebest::end_update();
        }
    }
    let _guard = AdmissionGuard;
    crate::egebest_releases::set_update_state("downloading",sequence);
    let endpoint = option_env!("EGEBEST_RELEASE_URL").unwrap_or_default();
    let url = url::Url::parse(endpoint)?.join(&format!("files/{sha}.{extension}"))?;
    if url.scheme() != "https" {
        bail!("Update download requires HTTPS");
    }
    let client = reqwest::blocking::Client::builder()
        .timeout(Duration::from_secs(180))
        .redirect(reqwest::redirect::Policy::none())
        .build()?;
    let mut response = client.get(url).send()?.error_for_status()?;
    let file = std::env::temp_dir().join(format!("egebest-update-{}.{extension}", uuid::Uuid::new_v4()));
    let result = (|| -> ResultType<()> {
        let mut output = OpenOptions::new()
            .write(true)
            .create_new(true)
            .open(&file)?;
        let mut total = 0_u64;
        let mut hash = Sha256::new();
        let mut buffer = [0_u8; 65536];
        loop {
            let count = response.read(&mut buffer)?;
            if count == 0 {
                break;
            }
            total += count as u64;
            if total > size {
                bail!("Update exceeds its signed size");
            }
            hash.update(&buffer[..count]);
            output.write_all(&buffer[..count])?;
        }
        output.sync_all()?;
        drop(output);
        if total != size || hex::encode(hash.finalize()) != sha {
            bail!("Update hash/size mismatch");
        }
        let expires = chrono::DateTime::parse_from_rfc3339(
            release["expiresAt"].as_str().unwrap_or_default(),
        )?;
        if expires.timestamp() <= chrono::Utc::now().timestamp() {
            bail!("Release expired during download");
        }
        let empty = Vec::new();
        let publisher = release["publisherThumbprints"].as_array().unwrap_or(&empty);
        if !msi {
        if publisher.is_empty() || publisher.len()>4 || publisher.iter().any(|p|p.as_str().map_or(true,|s|s.len()!=40||!s.bytes().all(|c|c.is_ascii_hexdigit()))) {
            bail!("Invalid publisher pin");
        }
        use std::os::windows::process::CommandExt;
        let powershell = std::path::PathBuf::from(std::env::var("SystemRoot")?)
            .join("System32/WindowsPowerShell/v1.0/powershell.exe");
        let verified = std::process::Command::new(powershell)
            .args(["-NoProfile", "-NonInteractive", "-Command",
                "$s=Get-AuthenticodeSignature -LiteralPath $env:EGB_UPDATE; if ($s.Status -eq 'Valid' -and ($env:EGB_PUBLISHER -split ',') -contains $s.SignerCertificate.Thumbprint) { exit 0 }; exit 1"])
            .env("EGB_UPDATE", &file).env("EGB_PUBLISHER", publisher.iter().filter_map(|p|p.as_str()).collect::<Vec<_>>().join(","))
            .creation_flags(0x08000000).status()?;
        if !verified.success() {
            bail!("Update publisher signature rejected");
        }
        }
        if !crate::updater::has_no_active_conns() {
            crate::egebest_releases::set_update_state("waiting-session",sequence);return Ok(());
        }
        use hbb_common::config::Config;
        let last=Config::get_option("egebest-update-attempt-sequence").parse::<u64>().unwrap_or_default();
        let attempts=if last==sequence {Config::get_option("egebest-update-attempt-count").parse::<u32>().unwrap_or_default()} else {0};
        if attempts>=3 {crate::egebest_releases::set_update_state("failed",sequence);return Ok(());}
        Config::set_option("egebest-update-attempt-sequence".into(),sequence.to_string());
        Config::set_option("egebest-update-attempt-count".into(),(attempts+1).to_string());
        crate::egebest_releases::set_update_state("installing",sequence);
        let Some(file_str) = file.to_str() else {
            bail!("Invalid update path");
        };
        // Upstream copies into protected installer staging and verifies SHA-256
        // again, so the downloaded path is not trusted at execution time.
        if msi {
            crate::platform::windows::egebest_msi_update::apply(file_str, release)?;
        } else {
            crate::platform::windows::egebest_transaction::apply(file_str, sha, sequence,
                publisher.iter().filter_map(|p|p.as_str().map(str::to_owned)).collect())?;
        }
        Ok(())
    })();
    if let Err(error) = std::fs::remove_file(&file) {
        if error.kind() != std::io::ErrorKind::NotFound {
            hbb_common::log::warn!("Update staging cleanup: {}", error);
        }
    }
    result
}
