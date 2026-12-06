use std::{
    collections::BTreeSet,
    time::{Duration, Instant},
};

pub const RECONNECT_GRACE: Duration = Duration::from_secs(180);

#[derive(Default)]
pub struct SupportPolicy {
    active: BTreeSet<i32>,
    deadline: Option<Instant>,
    updating: bool,
}

impl SupportPolicy {
    pub fn connected(&mut self, id: i32) -> bool {
        if self.updating {
            return false;
        }
        self.active.insert(id);
        self.deadline = None;
        true
    }

    pub fn begin_update(&mut self, now: Instant) -> bool {
        if self.updating || !self.active.is_empty() || self.remaining_seconds(now) > 0 {
            return false;
        }
        self.updating = true;
        true
    }

    pub fn end_update(&mut self) {
        self.updating = false;
    }
    pub fn updating(&self) -> bool {
        self.updating
    }

    pub fn disconnected(&mut self, id: i32, now: Instant) {
        if self.active.remove(&id) && self.active.is_empty() {
            self.deadline = Some(now + RECONNECT_GRACE);
        }
    }

    pub fn expire(&mut self, now: Instant) -> bool {
        if self.deadline.map_or(false, |deadline| now >= deadline) {
            self.deadline = None;
            return true;
        }
        false
    }

    pub fn active_count(&self) -> usize {
        self.active.len()
    }

    pub fn remaining_seconds(&self, now: Instant) -> u64 {
        self.deadline.map_or(0, |deadline| {
            let left = deadline.saturating_duration_since(now);
            left.as_secs() + u64::from(left.subsec_nanos() > 0)
        })
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn password_expires_at_three_minutes_not_before() {
        let now = Instant::now();
        let mut policy = SupportPolicy::default();
        policy.connected(1);
        assert!(!policy.expire(now + Duration::from_secs(10000)));
        policy.disconnected(1, now);
        assert!(!policy.expire(now + Duration::from_secs(179)));
        assert!(policy.expire(now + RECONNECT_GRACE));
        assert!(!policy.expire(now + RECONNECT_GRACE));
    }

    #[test]
    fn reconnection_cancels_expiry_and_last_disconnect_restarts_it() {
        let now = Instant::now();
        let mut policy = SupportPolicy::default();
        policy.connected(1);
        policy.disconnected(1, now);
        policy.connected(2);
        assert!(!policy.expire(now + Duration::from_secs(500)));
        policy.disconnected(2, now + Duration::from_secs(500));
        assert_eq!(
            policy.remaining_seconds(now + Duration::from_secs(501)),
            179
        );
    }

    #[test]
    fn another_connection_does_not_start_expiry() {
        let now = Instant::now();
        let mut policy = SupportPolicy::default();
        policy.connected(1);
        policy.connected(2);
        policy.disconnected(1, now);
        policy.disconnected(99, now);
        assert!(!policy.expire(now + Duration::from_secs(500)));
        assert_eq!(policy.active_count(), 1);
    }

    #[test]
    fn update_waits_for_session_and_grace_and_blocks_new_admission() {
        let now = Instant::now();
        let mut policy = SupportPolicy::default();
        assert!(policy.connected(1));
        assert!(!policy.begin_update(now));
        policy.disconnected(1, now);
        assert!(!policy.begin_update(now + Duration::from_secs(179)));
        assert!(policy.begin_update(now + RECONNECT_GRACE));
        assert!(!policy.connected(2));
        policy.end_update();
        assert!(policy.connected(2));
    }
}
