use super::{installer_files::ProtectedInstallFile, installer_handoff::{directory, InstallCommands}, installer_shell::{get_system_executable, path_for_cmd_environment}};
use hbb_common::{bail, ResultType};

pub(super) fn wrap(mut commands: InstallCommands, install: &str, exe: &str, reset: bool) -> ResultType<InstallCommands> {
    let source = std::env::current_exe()?;
    let parent = source.parent().ok_or_else(||hbb_common::anyhow::anyhow!("Missing package folder"))?;
    let manifest: Vec<String> = serde_json::from_slice(&std::fs::read(parent.join("egebest-payload.json"))?)?;
    if manifest.is_empty() || manifest.len()>10000 { bail!("Invalid package manifest"); }
    let plan = serde_json::json!({"app":crate::get_app_name(), "install":install, "exe":exe,
        "source":source, "reset":reset, "files":manifest, "userSid":super::current_process_user_sid_string()?,
        "sequence":option_env!("EGEBEST_BUILD_SEQUENCE").unwrap_or("0"),
        "role":crate::egebest_releases::role()});
    let config = ProtectedInstallFile::new(&directory::path()?.with_extension("json"), &serde_json::to_vec(&plan)?)?;
    let script = ProtectedInstallFile::new(&directory::path()?.with_extension("ps1"), include_bytes!("egebest_install.ps1"))?;
    let powershell = get_system_executable("WindowsPowerShell/v1.0/powershell.exe")?;
    let invoke = |phase: &str| -> ResultType<String> { Ok(format!(
        "set \"EGB_INSTALL_SCRIPT={}\"\r\nset \"EGB_INSTALL_PLAN={}\"\r\n\"{}\" -NoProfile -NonInteractive -Command \"& ([scriptblock]::Create([IO.File]::ReadAllText($env:EGB_INSTALL_SCRIPT))) -PlanFile $env:EGB_INSTALL_PLAN -Phase {phase}\"\r\nif not \"%errorlevel%\"==\"0\" exit /b %errorlevel%\r\n",
        path_for_cmd_environment(script.path())?, path_for_cmd_environment(config.path())?, path_for_cmd_environment(&powershell)?)) };
    commands.script = format!("{}\r\n{}\r\n{}", invoke("Prepare")?, commands.script, invoke("Verify")?);
    commands.files.extend([config, script]);
    Ok(commands)
}
