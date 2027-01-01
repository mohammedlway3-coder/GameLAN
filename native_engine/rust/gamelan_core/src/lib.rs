//! Portable deterministic simulation primitives for GameLAN.

/// A stable identifier for an entity within a world.
pub type EntityId = u64;

/// Minimal simulation clock. It deliberately has no wall-clock dependency,
/// making game logic easier to test and replay.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub struct SimulationClock {
    tick: u64,
    tick_rate: u32,
}

impl SimulationClock {
    pub fn new(tick_rate: u32) -> Result<Self, &'static str> {
        if tick_rate == 0 || tick_rate > 240 {
            return Err("tick_rate must be between 1 and 240");
        }
        Ok(Self { tick: 0, tick_rate })
    }

    pub fn tick(&self) -> u64 {
        self.tick
    }

    pub fn tick_rate(&self) -> u32 {
        self.tick_rate
    }

    pub fn advance(&mut self) -> u64 {
        self.tick = self.tick.saturating_add(1);
        self.tick
    }

    /// Simulation time in whole milliseconds, rounded down.
    pub fn elapsed_millis(&self) -> u64 {
        self.tick.saturating_mul(1_000) / u64::from(self.tick_rate)
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn rejects_invalid_tick_rates() {
        assert!(SimulationClock::new(0).is_err());
        assert!(SimulationClock::new(241).is_err());
    }

    #[test]
    fn advances_deterministically() {
        let mut clock = SimulationClock::new(60).unwrap();
        assert_eq!(clock.advance(), 1);
        assert_eq!(clock.advance(), 2);
        assert_eq!(clock.elapsed_millis(), 33);
    }

    #[test]
    fn tick_counter_saturates_instead_of_wrapping() {
        let mut clock = SimulationClock { tick: u64::MAX, tick_rate: 60 };
        assert_eq!(clock.advance(), u64::MAX);
    }
}
