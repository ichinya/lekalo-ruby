//! Inspect host-supplied names only. No project file is opened or executed.
use lekalo_runtime_v1::{Error, Runtime};
use serde_json::{json, Value};

const SCHEMA: &str = "lekalo/discovery/v1";
const FILES: &[&str] = &["Gemfile"];

fn inspect(input: Value) -> Result<Value, Error> {
    let invalid = || Error::new("discovery-input", "invalid discovery request");
    if input["schema"] != SCHEMA {
        return Err(invalid());
    }
    let files = input["files"]
        .as_array()
        .filter(|v| v.len() <= 10_000)
        .ok_or_else(invalid)?;
    let mut manifests = Vec::new();
    let mut hints = Vec::new();
    for file in files {
        let path = file["path"].as_str().ok_or_else(invalid)?;
        let name = path.rsplit('/').next().unwrap_or_default();
        if !FILES.contains(&name) {
            continue;
        }
        manifests.push(json!({"path":path, "detail":"ruby"}));
        hints.push(json!({"path":path,"label":"ruby","kind":"language","field":null,"confidence":"medium"}));
    }
    Ok(json!({
        "schema":SCHEMA, "manifests":manifests, "managers":[], "hints":hints,
        "workspaces":[], "tools":[], "gates":[], "modules":[], "names":[], "refused":[]
    }))
}

fn service() -> Runtime {
    Runtime::new("lekalo-ruby", env!("CARGO_PKG_VERSION"))
        .capabilities(["discovery/v1"])
        .operation("discovery.describe", |_| {
            Ok(json!({"schema":SCHEMA, "files":FILES, "reads":[]}))
        })
        .operation("discovery.inspect", inspect)
}

fn main() -> Result<(), Error> {
    service().serve().map(|_| ())
}

#[cfg(test)]
mod tests {
    use super::*;
    use lekalo_runtime_v1::{Request, PROTOCOL};

    #[test]
    fn matches_only_complete_file_names_and_keeps_source_order() {
        let paths = ["Gemfile", "app/Gemfile"];
        let files = paths
            .into_iter()
            .chain(["Gemfile.lock", "app/gemfile", "pom.xml"])
            .map(|path| json!({"path":path}))
            .collect::<Vec<_>>();
        let found = inspect(json!({"schema":SCHEMA, "files":files, "reads":[]})).unwrap();
        let wanted = paths.map(|path| json!({"path":path,"detail":"ruby"}));
        assert_eq!(found["manifests"], json!(wanted));
        assert_eq!(found["workspaces"], json!([]));
        assert_eq!(
            found["hints"],
            json!([
                {"path":"Gemfile","label":"ruby","kind":"language","field":null,"confidence":"medium"},
                {"path":"app/Gemfile","label":"ruby","kind":"language","field":null,"confidence":"medium"}
            ])
        );
    }

    #[test]
    fn bounds_the_request_and_refuses_malformed_input() {
        for input in [
            json!({}),
            json!({"schema":"unknown","files":[]}),
            json!({"schema":SCHEMA,"files":[{"path":null}]}),
            json!({"schema":SCHEMA,"files":vec![json!({"path":"x"});10_001]}),
        ] {
            assert!(inspect(input).is_err());
        }
        let request = Request {
            protocol: PROTOCOL.to_owned(),
            request_id: "sha256:bad".into(),
            operation: "discovery.describe".into(),
            input: json!({}),
        };
        assert!(service().handle_request(request).is_err());
    }
}
