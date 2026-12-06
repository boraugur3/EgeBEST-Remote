fn main() {
    #[cfg(windows)]
    {
        use std::io::Write;
        let mut res = winres::WindowsResource::new();
        println!("cargo:rerun-if-env-changed=EGEBEST_CUSTOMER");
        let egebest = std::env::var("EGEBEST_CUSTOMER").as_deref() == Ok("1");
        println!("cargo:rerun-if-env-changed=EGEBEST_OPERATOR");
        let operator = std::env::var("EGEBEST_OPERATOR").as_deref() == Ok("1");
        if egebest {
            println!("cargo:rerun-if-env-changed=EGEBEST_BUILD_SEQUENCE");
            let sequence = std::env::var("EGEBEST_BUILD_SEQUENCE")
                .ok().and_then(|value| value.parse::<u16>().ok())
                .unwrap_or_else(|| { eprintln!("Valid EGEBEST_BUILD_SEQUENCE required"); std::process::exit(1) });
            let version = format!("1.5.{sequence}");
            let number = (1u64 << 48) | (5u64 << 32) | ((sequence as u64) << 16);
            res.set("FileVersion", &version).set("ProductVersion", &version)
                .set_version_info(winres::VersionInfo::FILEVERSION, number)
                .set_version_info(winres::VersionInfo::PRODUCTVERSION, number);
            res.set("CompanyName", "EgeBEST")
                .set("ProductName", if operator { "EgeBEST Teknisyen" } else { "EgeBEST Remote" })
                .set("FileDescription", if operator { "EgeBEST Teknisyen" } else { "EgeBEST Remote" })
                .set("OriginalFilename", if operator { "EgeBEST-Teknisyen.exe" } else { "Egebest-Destek.exe" });
        }
        res.set_icon(if egebest {
            "../../flutter/windows/runner/resources/egebest_icon.ico"
        } else {
            "../../res/icon.ico"
        })
            .set_language(winapi::um::winnt::MAKELANGID(
                winapi::um::winnt::LANG_ENGLISH,
                winapi::um::winnt::SUBLANG_ENGLISH_US,
            ))
            .set_manifest_file("../../res/manifest.xml");
        match res.compile() {
            Err(e) => {
                write!(std::io::stderr(), "{}", e).unwrap();
                std::process::exit(1);
            }
            Ok(_) => {}
        }
    }
}
