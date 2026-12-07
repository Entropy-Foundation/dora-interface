/// Mock (non-native) implementation of `supra_oracle::supra_oracle_storage`
/// for use in `move test` runs only.
///
/// The production module (`../core/sources/supra_oracle_storage.move`)
/// declares these functions as `native`: their implementations live in the
/// Supra node binary, not in Move. When a dependent workspace runs
/// `move test`, the test VM has no native implementation registered and
/// every call aborts with MISSING_DEPENDENCY (code 1021)
/// ("Missing Native Function `get_price`") -- see
/// Entropy-Foundation/dora-interface#3 (`T_execute_increase_market_order`).
///
/// This package is a drop-in replacement for the `core` package with the
/// same module address (`supra_oracle::supra_oracle_storage`) and the same
/// public interface, but with deterministic mock bodies instead of `native`
/// declarations, so dependent workspaces can run `move test`.
///
/// It is NOT a replacement for production: never publish or deploy this
/// package, and never depend on it outside of test mode. Dependents enable
/// it by pointing their `core` dependency at this package for test runs,
/// e.g. in the dependent workspace's Move.toml:
///
/// ```toml
/// [dependencies]
/// core = { git = "https://github.com/Entropy-Foundation/dora-interface.git", rev = "<commit>", subdir = "supra/mainnet/core-mock" }
/// ```
///
/// (Pin `rev` to a commit hash in practice, and point at the fork/branch
/// that carries this package. Keep the real `core` package as the
/// dependency for production builds and publishing; use the mock only for
/// `move test` runs. Note: a `[dev-dependencies]` entry with the same name
/// does NOT replace the regular dependency in the Aptos toolchain -- the
/// `override = true` field is not recognized there -- so the dependency
/// itself must be swapped for the test run.)
///
/// Mock prices are deterministic and pair-dependent so tests are stable:
///   value     = (pair as u128 + 1) * 1_000_000_000
///   decimal   = 8
///   timestamp = 1_700_000_000
///   round     = 1
/// `does_pair_exist` always returns true and `get_oracle_holder_address`
/// returns @supra_oracle. Tests that need pair-specific prices should set
/// them up in their own test setup; these mocks only unblock execution.
///
/// Scope note: only `supra_oracle_storage` is mocked here, because that is
/// the module issue #3 is about. The sibling `core` modules
/// (`supra_oracle_hcc`, `supra_oracle_indices`, `supra_oracle_pull`) also
/// declare native functions and are intentionally NOT included; a dependent
/// that calls them from tests would hit the same class of error and needs
/// its own mocks for those modules.
module supra_oracle::supra_oracle_storage {
    use std::vector;

    /// Structure to define the Price Feed Data
    struct Price has store, drop {
        pair: u32,
        value: u128,
        decimal: u16,
        timestamp: u64,
        round: u64
    }

    /// Function which checks that is pair index is exist in OracleHolder
    public fun does_pair_exist(_pair_index: u32): bool {
        true
    }

    /// External view function
    /// It will return OracleHolder resource address
    public fun get_oracle_holder_address(): address {
        @supra_oracle
    }

    /// External view function
    /// It will return the priceFeedData value for that particular tradingPair
    public fun get_price(pair: u32): (u128, u16, u64, u64) {
        (((pair as u128) + 1) * 1_000_000_000, 8, 1_700_000_000, 1)
    }

    /// External view function
    /// It will return the priceFeedData value for that multiple tradingPair
    /// If any of the pairs do not exist in the OracleHolder, an empty vector will be returned for that pair.
    /// If a client requests 10 pairs but only 8 pairs exist, only the available 8 pairs' price data will be returned.
    public fun get_prices(pairs: vector<u32>): vector<Price> {
        let prices = vector::empty<Price>();
        let i = 0;
        let len = vector::length(&pairs);
        while (i < len) {
            let pair = *vector::borrow(&pairs, i);
            let (value, decimal, timestamp, round) = get_price(pair);
            vector::push_back(&mut prices, Price { pair, value, decimal, timestamp, round });
            i = i + 1;
        };
        prices
    }

    /// External public function
    /// It will return the extracted price value for the Price struct
    public fun extract_price(price: &Price): (u32, u128, u16, u64, u64) {
        (price.pair, price.value, price.decimal, price.timestamp, price.round)
    }

    /// External public function.
    /// This function will help to find the prices of the derived pairs
    /// Derived pairs are the one whose price info is calculated using two compatible pairs using either multiplication or division.
    /// Return values in tuple
    ///     1. derived_price : u32
    ///     2. decimal : u16
    ///     3. round-difference : u64
    ///     4. `"pair_id1" as compared to "pair_id2"` : u8 (Where 0=>EQUAL, 1=>LESS, 2=>GREATER)
    public fun get_derived_price(pair_id1: u32, _pair_id2: u32, _operation: u8): (u128, u16, u64, u8) {
        let (value, decimal, _timestamp, _round) = get_price(pair_id1);
        (value, decimal, 0, 0)
    }

    #[test]
    fun test_get_price_mock_returns_deterministic_tuple() {
        let (value, decimal, timestamp, round) = get_price(0);
        assert!(value == 1_000_000_000, 0);
        assert!(decimal == 8, 1);
        assert!(timestamp == 1_700_000_000, 2);
        assert!(round == 1, 3);
        // Price is pair-dependent: a different pair yields a different value.
        let (value_pair_1, _, _, _) = get_price(1);
        assert!(value_pair_1 == 2_000_000_000, 4);
    }

    #[test]
    fun test_does_pair_exist_and_oracle_holder_address_mocks() {
        assert!(does_pair_exist(0), 0);
        assert!(does_pair_exist(42), 1);
        assert!(get_oracle_holder_address() == @supra_oracle, 2);
    }

    #[test]
    fun test_get_prices_and_extract_price_mocks() {
        let pairs = vector::empty<u32>();
        vector::push_back(&mut pairs, 0);
        vector::push_back(&mut pairs, 1);
        let prices = get_prices(pairs);
        assert!(vector::length(&prices) == 2, 0);
        let (pair, value, decimal, timestamp, round) = extract_price(vector::borrow(&prices, 1));
        assert!(pair == 1, 1);
        assert!(value == 2_000_000_000, 2);
        assert!(decimal == 8, 3);
        assert!(timestamp == 1_700_000_000, 4);
        assert!(round == 1, 5);
    }

    #[test]
    fun test_get_derived_price_mock() {
        let (value, decimal, round_diff, comparison) = get_derived_price(0, 1, 0);
        assert!(value == 1_000_000_000, 0);
        assert!(decimal == 8, 1);
        assert!(round_diff == 0, 2);
        assert!(comparison == 0, 3);
    }
}
