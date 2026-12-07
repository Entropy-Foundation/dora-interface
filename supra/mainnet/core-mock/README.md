# core-mock (Supra mainnet) — mock de testes do `supra_oracle_storage`

Pacote substituto do `core` (`supra/mainnet/core`) **só para `move test`**.

O módulo de produção declara as funções do oráculo como `native` (a
implementação vive no binário do nó Supra), e a VM de testes não tem essa
implementação registrada: qualquer chamada a `get_price` aborta com
`MISSING_DEPENDENCY (code 1021)` — ver
Entropy-Foundation/dora-interface#3 (`T_execute_increase_market_order`).

Este pacote traz o mesmo módulo (`supra_oracle::supra_oracle_storage`, no
mesmo endereço) com implementações Move determinísticas no lugar das
declarações `native`. Uso (no `Move.toml` do workspace dependente, só para
rodar os testes):

```toml
[dependencies]
core = { git = "https://github.com/Entropy-Foundation/dora-interface.git", rev = "<commit>", subdir = "supra/mainnet/core-mock" }
```

Detalhes (valores mock, escopo e limitações) estão no comentário no topo de
`sources/supra_oracle_storage.move`.

**Nunca publique ou faça deploy deste pacote nem o use fora de testes.**
