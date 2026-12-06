pub fn enabled(value: &str) -> bool {
    value == "Y"
}

#[cfg(test)]
mod tests {
    #[test]
    fn optional_reporting_requires_explicit_consent() {
        assert!(!super::enabled(""));
        assert!(!super::enabled("N"));
        assert!(super::enabled("Y"));
    }
}
