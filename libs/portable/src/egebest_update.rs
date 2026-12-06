use std::{io, path::Path, process::Command, os::windows::process::CommandExt, time::{SystemTime,UNIX_EPOCH}};

pub struct LaunchLock(winapi::shared::ntdef::HANDLE);
impl Drop for LaunchLock {fn drop(&mut self){unsafe{winapi::um::handleapi::CloseHandle(self.0);}}}
pub fn acquire()->io::Result<Option<LaunchLock>>{
    let name:Vec<u16>="Local\\EgeBESTPortableLauncher".encode_utf16().chain(Some(0)).collect();
    unsafe{
        let handle=winapi::um::synchapi::CreateMutexW(std::ptr::null_mut(),0,name.as_ptr());
        if handle.is_null(){return Err(io::Error::last_os_error());}
        if winapi::um::errhandlingapi::GetLastError()==183 {winapi::um::handleapi::CloseHandle(handle);return Ok(None);}
        Ok(Some(LaunchLock(handle)))
    }
}

// The native verifier checks the signed manifest, role, version, expiry and
// complete download before returning 10. No installer or elevation is involved.
pub fn before_launch(payload: &Path)->io::Result<bool>{
    let original=std::env::current_exe()?;
    if std::fs::symlink_metadata(&original)?.file_type().is_symlink(){return Ok(false);}
    let parent=original.parent().ok_or_else(||io::Error::new(io::ErrorKind::InvalidInput,"EXE directory missing"))?;
    let stamp=SystemTime::now().duration_since(UNIX_EPOCH).map_err(io::Error::other)?.as_nanos();
    let staged=parent.join(format!(".egebest-update-{}-{stamp}.exe",std::process::id()));
    let backup=parent.join(format!(".egebest-previous-{}-{stamp}.exe",std::process::id()));
    let status=Command::new(payload).arg("--egebest-portable-fetch").arg(&staged).creation_flags(0x08000000).status()?;
    if status.code()!=Some(10){return Ok(false);}
    if !std::fs::metadata(&staged)?.is_file(){return Err(io::Error::new(io::ErrorKind::InvalidData,"Verified package missing"));}
    if let Err(error)=std::fs::rename(&original,&backup){let _=std::fs::remove_file(&staged);return Err(error);}
    if let Err(error)=std::fs::rename(&staged,&original){let _=std::fs::rename(&backup,&original);return Err(error);}
    match Command::new(&original).spawn(){
        Ok(_)=>{return Ok(true);}
        Err(error)=>{
            let _=std::fs::rename(&original,&staged);
            let _=std::fs::rename(&backup,&original);
            return Err(error);
        }
    }
}
