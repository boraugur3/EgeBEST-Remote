//! Customer-only, non-installing startup and verified portable update download.
use hbb_common::{bail, ResultType, sha2::{Digest, Sha256}};
use std::{io::{Read, Write}, path::Path, time::Duration};

pub fn entry() -> ResultType<()> {
    let args: Vec<String> = std::env::args().skip(1).collect();
    if args.first().map(String::as_str)==Some("--egebest-portable-fetch") {
        let result=args.get(1).ok_or_else(||hbb_common::anyhow::anyhow!("Missing staging path"))
            .and_then(|path| download(Path::new(path)));
        std::process::exit(match result {Ok(true)=>10,Ok(false)=>0,Err(_)=>2});
    }
    if args.iter().any(|a| matches!(a.as_str(), "--service"|"--server"|"--tray"|"--install"|"--silent-install"|"--egebest-update"|"--portable-service")) {
        bail!("Taşınabilir EgeBEST kurulmaz ve arka plan hizmeti başlatmaz.");
    }
    if args.is_empty() {
        // The UI owns this non-inheritable handle. Windows closes it on exit,
        // terminating only this app's child processes, including chat/CM.
        unsafe {
            use winapi::um::{jobapi2::*, processthreadsapi::GetCurrentProcess, handleapi::CloseHandle, winnt::*};
            let job=CreateJobObjectW(std::ptr::null_mut(),std::ptr::null());
            if job.is_null(){return Err(std::io::Error::last_os_error().into());}
            let mut limits: JOBOBJECT_EXTENDED_LIMIT_INFORMATION=std::mem::zeroed();
            limits.BasicLimitInformation.LimitFlags=JOB_OBJECT_LIMIT_KILL_ON_JOB_CLOSE;
            if SetInformationJobObject(job,JobObjectExtendedLimitInformation,&mut limits as *mut _ as _,std::mem::size_of_val(&limits) as u32)==0
                || AssignProcessToJobObject(job,GetCurrentProcess())==0 {
                let error=std::io::Error::last_os_error(); CloseHandle(job); return Err(error.into());
            }
        }
    }
    Ok(())
}

fn download(target: &Path) -> ResultType<bool> {
    if !target.is_absolute() || !target.file_name().and_then(|v|v.to_str()).map_or(false,|v|v.starts_with(".egebest-update-")&&v.ends_with(".exe")) {
        bail!("Invalid portable staging path");
    }
    let release=crate::egebest_releases::fetch()?;
    let installed=option_env!("EGEBEST_BUILD_SEQUENCE").unwrap_or("0").parse::<u64>()?;
    if release["buildSequence"].as_u64().unwrap_or_default()<=installed || release["paused"]==true { return Ok(false); }
    let device=crate::egebest_presence::device_id();
    if Sha256::digest(device.as_bytes())[0] as u64 *100/256 >= release["rolloutPercent"].as_u64().unwrap_or(0) {return Ok(false);}
    let sha=release["sha256"].as_str().unwrap_or_default();
    let size=release["size"].as_u64().unwrap_or_default();
    if sha.len()!=64 || !sha.bytes().all(|c|c.is_ascii_hexdigit()) || size==0 || size>512*1024*1024 || release["packageFile"]!=format!("{sha}.exe") {bail!("Invalid portable artifact");}
    let url=url::Url::parse(option_env!("EGEBEST_RELEASE_URL").unwrap_or_default())?.join(&format!("files/{sha}.exe"))?;
    let mut response=reqwest::blocking::Client::builder().timeout(Duration::from_secs(180)).redirect(reqwest::redirect::Policy::none()).build()?.get(url).send()?.error_for_status()?;
    let mut file=std::fs::OpenOptions::new().write(true).create_new(true).open(target)?;
    let result=(||->ResultType<bool>{
        let mut hash=Sha256::new(); let mut total=0u64; let mut buffer=[0u8;65536];
        loop {let n=response.read(&mut buffer)?;if n==0{break;}total+=n as u64;if total>size{bail!("Oversized portable update");}hash.update(&buffer[..n]);file.write_all(&buffer[..n])?;}
        file.sync_all()?;
        if total!=size || hex::encode(hash.finalize())!=sha {bail!("Portable update integrity failed");}
        if chrono::DateTime::parse_from_rfc3339(release["expiresAt"].as_str().unwrap_or_default())?.timestamp()<=chrono::Utc::now().timestamp(){bail!("Portable update expired");}
        Ok(true)
    })();
    drop(file);
    if result.is_err(){let _=std::fs::remove_file(target);}
    result
}
