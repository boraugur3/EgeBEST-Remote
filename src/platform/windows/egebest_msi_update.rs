use super::{installer_files::ProtectedInstallFile, installer_handoff::{directory, run_cmds, InstallCommands}, installer_shell::{get_system_executable, path_for_cmd_environment}, get_install_info};
use hbb_common::ResultType;
use std::path::Path;

// The caller verifies the pinned Ed25519 release signature, role, expiry and
// anti-rollback sequence. MSI remains subject to the Windows security policy.
pub fn apply(file: &str, release: &serde_json::Value) -> ResultType<()> {
    let sha = release["sha256"].as_str().ok_or_else(|| hbb_common::anyhow::anyhow!("Missing MSI digest"))?;
    let package = ProtectedInstallFile::copy_verified_msi(Path::new(file), sha)?;
    let (_, install, _, exe) = get_install_info();
    let config = serde_json::json!({"package":package.path(),"sha256":sha,
        "version":release["version"],"sequence":release["buildSequence"],
        "exeSha256":release["installedExeSha256"],"upgradeCode":release["upgradeCode"],
        "role":crate::egebest_releases::role(),"install":install,"exe":exe});
    let config_file = ProtectedInstallFile::new(&directory::path()?.with_extension("json"), &serde_json::to_vec(&config)?)?;
    let script = ProtectedInstallFile::new(&directory::path()?.with_extension("ps1"), include_bytes!("egebest_msi_update.ps1"))?;
    let powershell = get_system_executable("WindowsPowerShell/v1.0/powershell.exe")?;
    let command = format!("set \"EGB_SCRIPT={}\"\r\nset \"EGB_CONFIG={}\"\r\n\"{}\" -NoProfile -NonInteractive -Command \"& ([scriptblock]::Create([IO.File]::ReadAllText($env:EGB_SCRIPT))) -ConfigFile $env:EGB_CONFIG\"\r\nexit /b %ERRORLEVEL%", path_for_cmd_environment(script.path())?, path_for_cmd_environment(config_file.path())?, path_for_cmd_environment(&powershell)?);
    run_cmds(InstallCommands { script: command, files: vec![package,config_file,script] }, false, "EgeBEST MSI update")
}
