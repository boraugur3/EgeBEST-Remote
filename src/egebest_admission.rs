//! EgeBEST-only admission transport; no legacy rendezvous fallback.
use hbb_common::{anyhow::anyhow, bail, base64, config::Config, password_security, sodiumoxide::crypto::sign, timeout, tokio, ResultType, Stream};
use serde_json::{json, Value};
use std::time::Duration;

#[derive(Default, Debug, serde::Serialize, serde::Deserialize)]
struct OperatorSession { token: String, status: String }
fn operator_session_path() -> std::path::PathBuf {
    Config::file().with_file_name("egebest-operator-session.toml")
}
fn operator_session() -> OperatorSession {
    // Session windows may predate login. Read the user-owned file, not their
    // cached daemon configuration; the service must never overwrite this token.
    hbb_common::config::load_path(operator_session_path())
}
fn save_operator_session(token: &str, status: &str) -> ResultType<()> {
    save_operator_session_at(operator_session_path(), token, status)
}
fn save_operator_session_at(path: std::path::PathBuf, token: &str, status: &str) -> ResultType<()> {
    hbb_common::config::store_path(path, OperatorSession {
        token: password_security::encrypt_str_or_original(token, "00", 256),
        status: status.into(),
    })
}
lazy_static::lazy_static! {
    static ref HTTP_CLIENT: Result<reqwest::Client, reqwest::Error> = reqwest::Client::builder()
        .timeout(Duration::from_secs(15)).redirect(reqwest::redirect::Policy::none()).build();
}
pub fn authority() -> &'static str { option_env!("EGEBEST_ADMISSION_PUBLIC_KEY").unwrap_or("") }
fn endpoint() -> ResultType<String> {
    let s = option_env!("EGEBEST_ADMISSION_URL").ok_or_else(|| anyhow!("Admission endpoint is not configured"))?;
    let u = url::Url::parse(s)?;
    let local = option_env!("EGEBEST_ADMISSION_ALLOW_LOCAL_HTTP") == Some("1") && u.host_str() == Some("127.0.0.1");
    if (u.scheme() != "https" && !local) || !u.username().is_empty() || u.password().is_some() || u.query().is_some() || u.fragment().is_some() { bail!("Invalid admission endpoint"); }
    if base64::decode(authority())?.len() != 32 { bail!("Admission authority is not configured"); }
    Ok(s.trim_end_matches('/').to_owned())
}
fn secret_key() -> ResultType<sign::SecretKey> {
    sign::SecretKey::from_slice(&Config::get_key_pair().0).ok_or_else(|| anyhow!("Device identity unavailable"))
}
fn public_key() -> String { base64::encode(Config::get_key_pair().1) }
fn token() -> String { password_security::decrypt_str_or_original(&operator_session().token, "00").0 }
pub fn auth_status() -> String { operator_session().status }
pub fn login(value: String) {
    if let Err(error) = save_operator_session("", "pending") {
        hbb_common::log::error!("Could not start technician login: {error}");
        return;
    }
    std::thread::spawn(move || {
        let result = (|| -> ResultType<()> {
            let input: Value = serde_json::from_str(&value)?;
            let client = reqwest::blocking::Client::builder().timeout(Duration::from_secs(15)).redirect(reqwest::redirect::Policy::none()).build()?;
            let response = client.post(format!("{}/login", endpoint()?)).json(&json!({"username":input["username"],"password":input["password"],"pk":public_key()})).send()?.error_for_status()?;
            let result: Value = response.json()?;
            let t = result["token"].as_str().filter(|t| t.len() == 64).ok_or_else(|| anyhow!("Invalid login response"))?;
            save_operator_session(t, "ready")?;
            Ok(())
        })();
        if result.is_err() {
            if let Err(error) = save_operator_session("", "error") {
                hbb_common::log::error!("Could not clear technician login: {error}");
            }
        }
    });
}
async fn request(route: &str, data: Value, token: &str) -> ResultType<Value> {
    let client = HTTP_CLIENT.as_ref().map_err(|error|anyhow!("Admission HTTP client: {error}"))?;
    Ok(client.post(format!("{}/{}", endpoint()?, route)).bearer_auth(token).json(&data).send().await?.error_for_status()?.json().await?)
}
fn text<'a>(v: &'a Value, field: &str) -> ResultType<&'a str> { v[field].as_str().ok_or_else(|| anyhow!("Missing admission field")) }
async fn join(grant: &Value) -> ResultType<Stream> {
    join_with_key(grant, &secret_key()?).await
}
async fn join_with_key(grant: &Value, signing_key: &sign::SecretKey) -> ResultType<Stream> {
    let relay = text(grant,"relay")?;
    if relay.starts_with("ws") {
        let u = url::Url::parse(relay)?;
        let local = option_env!("EGEBEST_ADMISSION_ALLOW_LOCAL_HTTP") == Some("1") && u.host_str() == Some("127.0.0.1");
        if (u.scheme() != "wss" && !(local && u.scheme() == "ws")) || !u.username().is_empty() || u.password().is_some() { bail!("Invalid relay URL"); }
        // Upstream may retry invalid certificates when no TLS policy is cached.
        // Admission transport must never opt into that fallback.
        hbb_common::tls::upsert_tls_cache(relay, hbb_common::tls::TlsType::Rustls, false);
    }
    let mut stream = hbb_common::socket_client::connect_tcp(relay, 15000).await?;
    stream.set_max_packet_length(8192);
    let raw = timeout(15000,stream.next()).await?.ok_or_else(|| anyhow!("Admission closed"))??;
    let challenge: Value = serde_json::from_slice(&raw)?;
    let nonce=text(&challenge,"nonce")?;
    if challenge["protocol"] != "EGB1" || nonce.len()!=43 { bail!("Invalid admission challenge"); }
    let ticket=text(grant,"ticket")?;
    if ticket.len()>2048 { bail!("Invalid ticket"); }
    let proof=sign::sign_detached(format!("EGB1\n{}\n{}",nonce,ticket).as_bytes(), signing_key);
    stream.send_raw(serde_json::to_vec(&json!({"ticket":ticket,"proof":base64::encode(proof.to_bytes())}))?).await?;
    let raw=timeout(65000,stream.next()).await?.ok_or_else(|| anyhow!("Admission rejected"))??;
    if serde_json::from_slice::<Value>(&raw)?["ok"] != true { bail!("Admission rejected"); }
    stream.set_max_packet_length(usize::MAX);
    Ok(stream)
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn egebest_login_is_visible_to_fresh_session_readers() -> ResultType<()> {
        let dir = std::env::temp_dir().join(format!("egebest-login-test-{}", uuid::Uuid::new_v4()));
        std::fs::create_dir(&dir)?;
        let path = dir.join("operator.toml");
        save_operator_session_at(path.clone(), "", "pending")?;
        let before: OperatorSession = hbb_common::config::load_path(path.clone());
        let credential = "a".repeat(64);
        save_operator_session_at(path.clone(), &credential, "ready")?;
        let after: OperatorSession = hbb_common::config::load_path(path.clone());
        assert_eq!(before.status, "pending");
        assert_eq!(after.status, "ready");
        assert_eq!(password_security::decrypt_str_or_original(&after.token, "00").0, credential);
        assert!(!std::fs::read_to_string(&path)?.contains(&credential));
        save_operator_session_at(path.clone(), "", "error")?;
        let cleared: OperatorSession = hbb_common::config::load_path(path.clone());
        assert!(password_security::decrypt_str_or_original(&cleared.token, "00").0.is_empty());
        std::fs::remove_file(path)?;
        std::fs::remove_dir(dir)?;
        Ok(())
    }

    #[tokio::test]
    #[ignore = "requires scripts/admission-test-server.js and explicit local fixture"]
    async fn admission_wire_pair_encrypts_and_rejects_replay() -> ResultType<()> {
        let file=std::env::var("EGEBEST_ADMISSION_TEST_FIXTURE")?;
        let fixture:Value=serde_json::from_slice(&std::fs::read(file)?)?;
        if text(&fixture,"url")? != endpoint()? || text(&fixture,"publicKey")? != authority() { bail!("Wrong test fixture"); }
        let (op_pk,op_sk)=sign::gen_keypair();let (customer_pk,customer_sk)=sign::gen_keypair();
        let login=request("login",json!({"username":fixture["username"],"password":fixture["password"],"pk":base64::encode(op_pk.0)}),"").await?;
        let enrolled=request("enroll",json!({"pk":base64::encode(customer_pk.0)}),"").await?;
        let grant=request("session",json!({"id":enrolled["id"],"kind":"desktop"}),text(&login,"token")?).await?;
        let pending=request("poll",json!({}),text(&enrolled,"token")?).await?;
        let customer_grant=&pending["sessions"][0];
        let authority_pk=sign::PublicKey::from_slice(&base64::decode(authority())?).ok_or_else(||anyhow!("Invalid authority"))?;
        let signed=base64::decode(text(&grant,"signedIdPk")?)?;
        let (id,pk)=crate::decode_id_pk(&signed,&authority_pk)?;
        assert_eq!(id,text(&enrolled,"id")?);assert_eq!(pk,customer_pk.0);
        let (mut op,mut customer)=tokio::try_join!(join_with_key(&grant,&op_sk),join_with_key(customer_grant,&customer_sk))?;
        let key=hbb_common::sodiumoxide::crypto::secretbox::gen_key();
        op.set_key(key.clone());customer.set_key(key);
        op.send_raw(b"EgeBEST file payload".to_vec()).await?;
        assert_eq!(&timeout(5000,customer.next()).await?.ok_or_else(||anyhow!("closed"))??[..],b"EgeBEST file payload");
        customer.send_raw(b"EgeBEST chat response".to_vec()).await?;
        assert_eq!(&timeout(5000,op.next()).await?.ok_or_else(||anyhow!("closed"))??[..],b"EgeBEST chat response");
        assert!(join_with_key(&grant,&op_sk).await.is_err());
        drop(op);drop(customer);
        request("logout",json!({}),text(&login,"token")?).await?;
        Ok(())
    }
}
pub async fn operator_connect(peer: &str, files: bool) -> ResultType<(Stream,Vec<u8>)> {
    let credential=token();if credential.is_empty(){bail!("Önce teknisyen hesabınıza giriş yapın");}
    let grant=match request("session",json!({"id":peer,"kind":if files {"files"}else{"desktop"}}),&credential).await {
        Ok(grant) => grant,
        Err(error) => {
            if error.downcast_ref::<reqwest::Error>().and_then(|e|e.status()) == Some(reqwest::StatusCode::UNAUTHORIZED) {
                save_operator_session("", "error")?;
                bail!("Önce teknisyen hesabınıza giriş yapın");
            }
            return Err(error);
        }
    };
    if text(&grant,"authority")? != authority(){bail!("Admission authority mismatch");}
    let signed=base64::decode(text(&grant,"signedIdPk")?)?;
    let stream=join(&grant).await?;
    Ok((stream,signed))
}
pub async fn customer_loop(server: crate::server::ServerPtr) {
    loop {
        if Config::get_option("stop-service")=="Y" { hbb_common::sleep(2.).await; continue; }
        let result=customer_run(server.clone()).await;
        Config::update_latency("egebest-admission",0);
        if result.is_err(){hbb_common::log::trace!("EgeBEST admission disconnected");}
        hbb_common::sleep(5.).await;
    }
}
async fn customer_run(server: crate::server::ServerPtr) -> ResultType<()> {
    let enrolled=request("enroll",json!({"pk":public_key()}),"").await?;
    let id=text(&enrolled,"id")?;
    if id.len()!=9 || !id.bytes().all(|b|b.is_ascii_digit()){bail!("Invalid assigned ID");}
    Config::set_id(id);
    let credential=text(&enrolled,"token")?;
    let mut seen=std::collections::HashSet::new();
    loop {
        if Config::get_option("stop-service")=="Y" { bail!("Service stopped"); }
        let result=match request("poll",json!({}),credential).await {
            Ok(value)=>value,
            Err(error)=>{
                Config::update_latency("egebest-admission",0);
                if error.downcast_ref::<reqwest::Error>().and_then(|e|e.status()) == Some(reqwest::StatusCode::UNAUTHORIZED) { return Err(error); }
                hbb_common::sleep(5.).await;
                continue;
            }
        };
        Config::update_latency("egebest-admission",1);
        Config::set_key_confirmed(true);
        let pending=result["sessions"].as_array().ok_or_else(|| anyhow!("Invalid poll response"))?;
        let current:std::collections::HashSet<String>=pending.iter().filter_map(|s|s["session"].as_str().map(str::to_owned)).collect();
        seen.retain(|id|current.contains(id));
        for grant in pending {
            let sid=text(grant,"session")?.to_owned();if !seen.insert(sid){continue;}
            let grant=grant.clone();let server=server.clone();
            tokio::spawn(async move {
                if let Ok(stream)=join(&grant).await {
                    let addr=stream.local_addr();
                    let _=crate::server::create_tcp_connection(server,stream,addr,true,Default::default()).await;
                }
            });
        }
        hbb_common::sleep(2.).await;
    }
}
