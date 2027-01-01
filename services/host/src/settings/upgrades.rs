//! One-off changes to stored settings, apart from the version number, which a
//! backup carries and an older app refuses when it is newer than its own.

use serde_json::{json, Value as Json};

use super::app::PRIMARY_COLORS;

pub(crate) const LATEST: i64 = STEPS.len() as i64;

const STEPS: [fn(&mut Json); 9] = [
    reset_colors,
    keep_glass_look,
    follow_system_colors,
    turn_off_sidebar_blur,
    fix_default_hosts,
    nikki_primary,
    nikki_install_defaults,
    nikki_keep_colors,
    nikki_keep_colors,
];

pub(crate) fn run(settings: &mut Json, from: i64) {
    let done = usize::try_from(from).unwrap_or(0);
    for step in STEPS.iter().skip(done) {
        step(settings);
    }
}

const NIKKI_PRIMARY: i64 = 0xFFE1_6A98;

fn theme(settings: &mut Json) -> &mut Json {
    &mut settings["themeProps"]
}

fn colors(theme: &Json) -> Vec<i64> {
    let colors = theme["primaryColors"].as_array().into_iter().flatten();
    colors.filter_map(Json::as_i64).collect()
}

fn distinct(colors: impl IntoIterator<Item = i64>) -> Vec<i64> {
    let mut found = vec![];
    for color in colors {
        if !found.contains(&color) {
            found.push(color);
        }
    }
    found
}

fn reset_colors(settings: &mut Json) {
    let theme = theme(settings);
    theme["primaryColor"] = NIKKI_PRIMARY.into();
    theme["primaryColors"] = serde_json::from_str(PRIMARY_COLORS).expect("a default is JSON");
    theme["colorStyle"] = "vivid".into();
}

/// The standard glass became the ultra tier when a lighter one joined it.
fn keep_glass_look(settings: &mut Json) {
    let glass = &mut theme(settings)["liquidGlass"];
    if *glass == "standard" {
        *glass = "ultra".into();
    }
}

fn recolor(settings: &mut Json, now: impl Fn(i64) -> i64) {
    let theme = theme(settings);
    if let Some(color) = theme["primaryColor"].as_i64() {
        theme["primaryColor"] = now(color).into();
    }
    theme["primaryColors"] = distinct(colors(theme).into_iter().map(now)).into();
}

fn follow_system_colors(settings: &mut Json) {
    recolor(settings, |color| match color {
        0xFFAF_52DE => 0xFFCB_30E0,
        0xFFFF_3B30 => 0xFFFF_383C,
        0xFFFF_9500 => 0xFFFF_8D28,
        color => color,
    });
}

/// Releases stored it on while its switch stayed hidden.
fn turn_off_sidebar_blur(settings: &mut Json) {
    theme(settings)["sidebarBlur"] = false.into();
}

/// Wrong former defaults, which stored lists keep as the user's own entries.
fn fix_default_hosts(settings: &mut Json) {
    let tens: Vec<_> = (0..10).map(|n| format!("172.2{n}.*")).collect();
    let tens: Vec<_> = tens.iter().map(String::as_str).collect();
    replace(
        &mut settings["networkProps"]["bypassDomain"],
        &[("172.2*", &tens)],
    );
    replace(
        &mut settings["patchClashConfig"]["dns"]["fake-ip-filter"],
        &[
            ("dns.msftnsci.com", &["dns.msftncsi.com"]),
            ("www.msftnsci.com", &["www.msftncsi.com"]),
        ],
    );
}

fn replace(hosts: &mut Json, former: &[(&str, &[&str])]) {
    let given = hosts.as_array().cloned().unwrap_or_default();
    let mut found: Vec<Json> = vec![];
    for host in &given {
        match former.iter().find(|(name, _)| host == name) {
            None => found.push(host.clone()),
            Some((_, now)) => {
                let missing = now.iter().map(|host| Json::from(*host));
                let missing = missing.filter(|host| !given.contains(host));
                for host in missing {
                    if !found.contains(&host) {
                        found.push(host);
                    }
                }
            }
        }
    }
    *hosts = found.into();
}

fn nikki_primary(settings: &mut Json) {
    let theme = theme(settings);
    if matches!(
        theme["primaryColor"].as_i64(),
        Some(0xFF00_7AFF | 0xFF00_88FF | 0xFF21_96F3 | 0xFF2E_73F5)
    ) {
        theme["primaryColor"] = NIKKI_PRIMARY.into();
        let mut palette = colors(theme);
        palette.retain(|color| *color != NIKKI_PRIMARY);
        palette.insert(0, NIKKI_PRIMARY);
        theme["primaryColors"] = palette.into();
    }
}

fn nikki_install_defaults(settings: &mut Json) {
    settings["appSettingProps"]["updateChannel"] = json!("pre");
}

fn nikki_keep_colors(_: &mut Json) {}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn migrates_legacy_blue_only_and_keeps_later_user_choices() {
        for color in [0xFF00_7AFF_i64, 0xFF00_88FF, 0xFF21_96F3, 0xFF2E_73F5] {
            let mut value = json!({"themeProps": {"primaryColor": color, "primaryColors": [color, NIKKI_PRIMARY]}});
            run(&mut value, 5);
            assert_eq!(value["themeProps"]["primaryColor"], NIKKI_PRIMARY);
            assert_eq!(value["themeProps"]["primaryColors"], json!([NIKKI_PRIMARY, color]));
            assert_eq!(value["appSettingProps"]["updateChannel"], "pre");
        }
        for color in [0xFFFF_383C_i64, 0xFFF0_4D13, 0xFF12_3456, 0xFF00_7AFF] {
            let mut value = json!({
                "themeProps": {"primaryColor": color, "primaryColors": [color]},
                "appSettingProps": {"updateChannel": "stable", "statusCardStyle": "classic"},
            });
            let saved = value.clone();
            run(&mut value, 7);
            assert_eq!(value, saved);
        }
    }
}
