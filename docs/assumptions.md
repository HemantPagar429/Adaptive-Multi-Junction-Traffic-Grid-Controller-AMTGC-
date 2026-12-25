# Assumptions

- One synchronous clock with active-high synchronous reset; 10 ns simulation period.
- Density is pre-encoded as 3 bits (0-7); green duration bounds are 5-20 cycles in the verification configuration.
- Wave delay is four clock cycles in the integration test; configured RTL delay must be at least three.
- Pending pedestrian requests persist until service completion; grant priority rotates on withdrawal of the granted request. Two completed requests may restore initial priority. Alternating contention is tested independently by withdrawing only the winner.
- Timing parameters are for simulation, not deployment. Real-world sensor interfaces, fault-tolerant hardware and road safety certification are outside scope.
- Simulation evidence is revision-specific and must not be backdated or reconstructed.
