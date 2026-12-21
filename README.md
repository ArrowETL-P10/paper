# ArrowETL — Paper Spine
## Working title
**ArrowETL: An Arrow-based Batch-First ETL Runtime with Python Interoperability**

## One-sentence thesis

> ArrowETL is a batch-first ETL runtime that separates stateless Arrow-native transformations from stateful data-warehouse operations, exposing cached dimensions, SCD2, fact tables, and sinks to Python over Arrow data.

The contribution is not “Rust replaces Python.” It is a division of labour:

- General transformations remain in Python/Polars/PyArrow (or other Arrow-native tools).
- Stateful warehouse operations — dimension caches, surrogate keys, SCD2 versioning, fact buffering, sink coordination, and transactions — live in a batch-oriented Rust/Arrow core.
- Python and the Rust core exchange Arrow batches through the Arrow C Data Interface, preserving Python ecosystem interoperability while enabling native multi-threaded execution.

## Motivation

Programmatic ETL in Python, as represented by `pygrametl`, expresses warehouse semantics naturally through dimensions, SCD2, and fact tables, but operates on row/dictionary objects. That has two costs:

1. **Execution overhead:** per-row Python/dictionary processing, interpreter overhead, and limited native concurrency.
2. **Ecosystem mismatch:** modern data processing increasingly uses columnar Arrow data and engines such as Polars, PyArrow, and DataFusion. Row-oriented ETL tools do not compose naturally with these batch-oriented APIs.

Conversely, Arrow-native tools are strong at stateless scans, joins, filters, and column transformations, but do not provide stateful warehouse ETL abstractions out of the box: cached dimension lookup, surrogate-key assignment, SCD2 active-version tracking, fact batching, and sink coordination.

The gap is therefore how to combine Python’s ecosystem and programmatic workflow control with batch/columnar stateful ETL execution.

## Core idea

**Stateless transformations stay in Arrow-native tools; stateful warehouse operations move into ArrowETL’s batch-first runtime.**

This separation drives the design:

- **Python API:** dimensions, SCD2, fact tables, and sinks accept/return Arrow data (PyArrow batches/arrays; compatible with Polars through Arrow).
- **Rust core:** batch-level traits and implementations for dimensions, SCD2, facts, and sinks; Arrow-native merge join; background writer thread; Postgres/CSV/Parquet/memory sink adapters.
- **Interoperability boundary:** Arrow C Data Interface / PyCapsule conversion with the GIL released around Rust work.
- **Streaming:** Python/Polars transformations and ArrowETL loading process batches incrementally rather than materialising the full transformed table.

## Research questions

- **RQ1 — Design and API:** How can stateful ETL abstractions (dimensions, SCD2, fact tables, sinks) be represented over Arrow batches and exposed to Python and Arrow-native tools without breaking composability?
- **RQ2 — Performance and bottleneck movement:** How do execution path and sink choice affect wall time, CPU utilisation, and memory, and where do bottlenecks move between transformation, stateful ETL, and loading? How does ArrowETL compare with a representative row-oriented ETL baseline (`pygrametl`) on a shared warehouse workload?
- **RQ3 — Scaling and interoperability overhead:** How does performance scale with workload size, and where is the cost of cross-language/columnar interoperability — transformations, bindings, stateful ETL, or sinks?

## Contributions

1. **Batch-first ETL abstraction model** — `Dimension`, `SCD2`, `FactTable`, `Sink`, prefill/reader interfaces, deterministic batch-level key assignment, and SCD semantics.
2. **Hybrid execution architecture** — Python/Polars/PyArrow transformations feeding a Rust/Arrow core for stateful ETL and sink coordination, with a streaming producer/consumer/writer pipeline.
3. **Python interoperability** — practical Arrow-native Python API requiring no rewrite of transformations in Rust; integration with PyArrow/Polars data and streaming batch execution.
4. **Empirical characterisation** — wall time, CPU utilisation, and PSS (peak/time-weighted mean/percentiles) across Rust vs Python/Polars execution paths and memory/CSV/Parquet/Postgres sinks; scaling over workload size; additional workload profiles; memory/bottleneck attribution; plus one comparison against `pygrametl` as an external row-oriented ETL reference.
5. **Output-path characterisation** — memory as a lower bound, CSV/Parquet file sinks, and Postgres as a database-bound sink; where the bottleneck moves and how much memory comes from transformation, interoperability, and ETL state.


## Experiment matrix

| Axis | Cases | Purpose |
|---|---|---|
| Internal baselines / isolation | memory sink lower bound; transform-only, Arrow conversion, load-only | Separate transformation, binding, ETL, and sink costs |
| External baseline | `pygrametl` sequential / best P9 configurations on the shared workload | Representative row-oriented ETL reference; one comparison, not the primary axis |
| Implementations | ArrowETL Rust workflow; ArrowETL Python + Polars workflow | Native runtime vs Python/Arrow interop |
| Workloads | Star-schema warehouse workload (same as P9: 100 webpages / 4.5M facts) | Row/state-heavy stress case and shared external workload |
| Workload scaling | 25, 50, 75, 100 webpages | Scaling of wall/CPU/memory |
| Additional profiles | Vector-friendly/transform-heavy; higher-cardinality or different SCD/transform mix | Avoid single-workload conclusions |
| Sinks | memory, CSV, Parquet, Postgres | Isolate ETL, file serialization, and database bottlenecks |
| Interop breakdown | Polars transform only, Arrow conversion, ArrowETL load only, full workflow | Attribute CPU and PSS to transformation vs bindings vs runtime vs sinks |
| Correctness | Warehouse fingerprint / row counts / oracle comparison | Verify semantic equivalence across paths and sinks |

### Metrics

- Wall-clock time (median, min/max across repeated runs)
- CPU time and CPU utilisation (`CPU / wall`)
- Peak PSS and time-weighted PSS mean / p95 / median (process tree excluded database-server resources, consistent with P9)
- Correctness: warehouse fingerprint, row counts, SCD/update semantics

### Fairness and measurement considerations
- **System setup:** reuse P9’s core pinning/Postgres placement and document whether database-server resources are excluded; state sampling interval and warmup/repetition protocol.

## Paper structure

1. **Abstract** — problem, ArrowETL design, Python/Arrow interop, headline performance/memory and bottleneck findings.
2. **Introduction** — row-oriented ETL vs columnar ecosystem gap; separation of stateless transformations and stateful warehouse work; contributions.
3. **Background** — ETL and `pygrametl` abstractions; Arrow, PyArrow, Polars, DataFusion; Python↔native interop; P9 findings as context.
4. **Design** — requirements; architecture diagram; batch abstractions; dimensions/SCD2/facts/sinks; execution model and pipeline; Python API; correctness/ordering semantics.
5. **Implementation** — Rust/Arrow/DataFusion/ADBC/PyO3/Arrow C Data Interface; sink adapters; streaming Python integration; prefill/state restoration.
6. **Experimental Setup** — hardware/software, workloads, baselines, sinks, metrics, oracle validation, tuning, and measurement protocol.
7. **Results** — Rust vs Python/Polars execution path; sink/bottleneck comparison; interoperability/memory attribution; scaling and additional workload profiles; external comparison with `pygrametl`.
8. **Discussion** — where batch-first ETL wins/loses; when Python interop is worth the overhead; design tradeoffs; limitations and threats to validity.
9. **Related Work** — `pygrametl` and programmatic ETL; columnar engines and Arrow; ETL optimisation/scheduling; Python/native interoperability.
10. **Conclusion and Future Work** — summary; SCD state prefill/incremental loading, additional sinks/workloads, distributed execution, formal usability study.

## Scope and known limitations

- Single-node runtime; no distributed execution.
- Synthetic star-schema workloads; generalisability depends on workload mix.
- SCD2 semantics are order-sensitive; deterministic input order is required.

