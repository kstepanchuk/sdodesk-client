pub(super) fn authorization_header(token: &str) -> String {
    format!("Authorization: Bearer {token}")
}

pub(super) fn valid_connection_ticket_path(path: &str) -> bool {
    path.strip_prefix('/').is_some_and(|path| {
        path.split('/').all(|segment| {
            !segment.is_empty()
                && segment != "."
                && segment != ".."
                && segment
                    .bytes()
                    .all(|c| c.is_ascii_alphanumeric() || matches!(c, b'.' | b'_' | b'~' | b'-'))
        })
    })
}

pub(super) fn connection_ticket_status_error(status: u16) -> Option<&'static str> {
    match status {
        200..=299 => None,
        401 => Some("SDOdesk session rejected. Sign out and sign in again"),
        403 => Some("This account is not allowed to request a connection ticket"),
        404 | 405 => {
            Some("Connection ticket endpoint is not available on the configured API server")
        }
        429 => Some("Too many connection ticket requests. Try again shortly"),
        500..=599 => Some("Connection ticket service is temporarily unavailable"),
        _ => Some("Unexpected response from the connection ticket endpoint"),
    }
}

#[cfg(test)]
mod connection_ticket_tests {
    use super::{
        authorization_header, connection_ticket_status_error, valid_connection_ticket_path,
    };

    #[test]
    fn ticket_authorization_uses_transport_header_format() {
        let header = authorization_header("test-token");
        assert_eq!(
            header.split_once(": "),
            Some(("Authorization", "Bearer test-token"))
        );
    }

    #[test]
    fn ticket_path_stays_on_configured_api_origin() {
        assert!(valid_connection_ticket_path("/api/sdo/ticket"));
        for path in [
            "",
            "/",
            "//other",
            "/api/../ticket",
            "/api/?x=1",
            "/api/%2e",
            "/api/ticket\n",
        ] {
            assert!(!valid_connection_ticket_path(path), "{path}");
        }
    }

    #[test]
    fn ticket_error_distinguishes_session_from_server_failure() {
        assert_eq!(connection_ticket_status_error(200), None);
        assert!(connection_ticket_status_error(401)
            .unwrap()
            .contains("sign in again"));
        assert!(connection_ticket_status_error(503)
            .unwrap()
            .contains("temporarily unavailable"));
        assert_ne!(
            connection_ticket_status_error(401),
            connection_ticket_status_error(403)
        );
        assert_ne!(
            connection_ticket_status_error(401),
            connection_ticket_status_error(404)
        );
    }
}
