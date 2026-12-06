use super::{installer_files::ProtectedInstallFile, installer_handoff::{directory,run_cmds,InstallCommands},installer_shell::{get_system_executable,path_for_cmd_environment},get_install_info};
use hbb_common::ResultType;
use std::path::Path;

pub fn apply(file:&str,sha:&str,sequence:u64,publishers:Vec<String>) -> ResultType<()> {
    let package=ProtectedInstallFile::copy_verified(Path::new(file),sha)?;
    let backup=directory::path()?.with_extension("rollback");
    directory::create(&backup)?;
    let (registry,install,_,exe)=get_install_info();
    let config=serde_json::json!({"registry":registry,"install":install,"exe":exe,"backup":backup,"package":package.path(),"sha256":sha,"sequence":sequence,"role":crate::egebest_releases::role(),"publishers":publishers,"app":crate::get_app_name()});
    let config_file=ProtectedInstallFile::new(&directory::path()?.with_extension("json"),&serde_json::to_vec(&config)?)?;
    let script=ProtectedInstallFile::new(&directory::path()?.with_extension("ps1"),include_bytes!("egebest_transaction.ps1"))?;
    let powershell=get_system_executable("WindowsPowerShell/v1.0/powershell.exe")?;
    // The script is compiled into the signed application and staged with the
    // same protected ACL as the installer. No execution-policy setting changes.
    let command=format!("set \"EGB_SCRIPT={}\"\r\nset \"EGB_CONFIG={}\"\r\n\"{}\" -NoProfile -NonInteractive -Command \"& ([scriptblock]::Create([IO.File]::ReadAllText($env:EGB_SCRIPT))) -ConfigFile $env:EGB_CONFIG\"\r\nexit /b %ERRORLEVEL%",path_for_cmd_environment(script.path())?,path_for_cmd_environment(config_file.path())?,path_for_cmd_environment(&powershell)?);
    run_cmds(InstallCommands{script:command,files:vec![package,config_file,script]},false,"EgeBEST update")
}
