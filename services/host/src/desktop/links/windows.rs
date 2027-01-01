use std::io;

use windows_sys::Win32::Foundation::ERROR_FILE_NOT_FOUND;
use windows_sys::Win32::System::Registry::{HKEY_CLASSES_ROOT, HKEY_CURRENT_USER, KEY_READ};

use super::entries::{url_command, url_protocol_key, URL_COMMAND_KEY, URL_PROTOCOL_VALUE};
use super::SCHEMES;
use crate::desktop::registry::Key;

pub fn claim(executable: &str) -> io::Result<()> {
    let refused = SCHEMES
        .into_iter()
        .filter(|scheme| !register(scheme, executable));
    let refused = refused.collect::<Vec<_>>();
    match refused.is_empty() {
        true => Ok(()),
        false => Err(io::Error::other(format!(
            "not written: {}",
            refused.join(", ")
        ))),
    }
}

fn register(scheme: &str, executable: &str) -> bool {
    match Key::open_with(HKEY_CLASSES_ROOT, scheme, KEY_READ) {
        Ok(existing) => {
            let command = Key::open(existing.0, URL_COMMAND_KEY).and_then(|key| key.string(""));
            if !command.as_deref().is_some_and(stale_nikki_command) {
                return true;
            }
        }
        Err(ERROR_FILE_NOT_FOUND) => {}
        Err(_) => return false,
    }
    let Some(protocol) = Key::create(HKEY_CURRENT_USER, &url_protocol_key(scheme)) else {
        return false;
    };
    protocol.set_string(URL_PROTOCOL_VALUE, "")
        && Key::create(protocol.0, URL_COMMAND_KEY)
            .is_some_and(|command| command.set_string("", &url_command(executable)))
}

fn stale_nikki_command(command: &str) -> bool {
    let Some(path) = command
        .strip_prefix('"')
        .and_then(|s| s.strip_suffix(r#"" "%1""#))
    else {
        return false;
    };
    if path.starts_with(r"\\") {
        return false;
    }
    let path = std::path::Path::new(path);
    path.file_name()
        .and_then(|name| name.to_str())
        .is_some_and(|name| name.eq_ignore_ascii_case("NikkiClash.exe"))
        && matches!(path.try_exists(), Ok(false))
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn repairs_only_a_missing_nikki_handler() {
        assert!(stale_nikki_command(&url_command(r"missing\NikkiClash.exe")));
        assert!(!stale_nikki_command(&url_command(r"other\FlClash.exe")));
        assert!(!stale_nikki_command(&url_command(r"other\341Clash.exe")));
        assert!(!stale_nikki_command(r#""NikkiClash.exe" --open "%1""#));
        assert!(!stale_nikki_command(&url_command(r"\\share\NikkiClash.exe")));
    }
}
